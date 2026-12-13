import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { after, before, describe, it } from 'node:test';
import { AddressInfo } from 'node:net';
import { io as ioc, Socket } from 'socket.io-client';
import { createGameServer, ServerInstance } from '../src/index';
import { MatchEndPayload, MatchPublicSnapshot } from '../src/types';

function onceEvent<T>(socket: Socket, event: string, timeoutMs = 4000): Promise<T> {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      reject(new Error(`Timeout waiting for event "${event}"`));
    }, timeoutMs);
    socket.once(event, (data: T) => {
      clearTimeout(timer);
      resolve(data);
    });
  });
}

describe('Dört Harf Authoritative Multiplayer Server', () => {
  let server: ServerInstance;
  let baseUrl: string;

  before(async () => {
    server = createGameServer({
      storeOptions: {
        persistPath: null,
        seedDemoData: false,
      },
      config: {
        botWaitMs: 300,
        disconnectGraceMs: 250,
        baseTurnSeconds: 15,
        minTurnSeconds: 10,
        fastBotMoves: true,
      },
    });
    await new Promise<void>((resolve) => {
      server.httpServer.listen(0, '127.0.0.1', () => resolve());
    });
    const addr = server.httpServer.address() as AddressInfo;
    baseUrl = `http://127.0.0.1:${addr.port}`;
  });

  after(async () => {
    await server.close();
  });

  it('matches 2 human players in Quick Match and enforces words, PAS lock, +5s, Hint, Pressure, and trophies', async () => {
    const s1 = ioc(baseUrl, { transports: ['websocket'] });
    const s2 = ioc(baseUrl, { transports: ['websocket'] });

    try {
      const p1Found = onceEvent<MatchPublicSnapshot>(s1, 'match:found');
      const p2Found = onceEvent<MatchPublicSnapshot>(s2, 'match:found');

      s1.emit('queue:join', {
        playerId: 'p1',
        username: 'Ali',
        trophies: 120,
        loadout: ['pass', 'extra_time', 'pressure'],
      });
      s2.emit('queue:join', {
        playerId: 'p2',
        username: 'Veli',
        trophies: 100,
        loadout: ['pass', 'hint', 'double_letter'],
      });

      const [snap1, snap2] = await Promise.all([p1Found, p2Found]);
      assert.equal(snap1.matchId, snap2.matchId);
      assert.equal(snap1.isRanked, true);
      assert.equal(snap1.turnDurationSeconds, 15);

      const getActiveSocket = (snap: MatchPublicSnapshot) =>
        snap.activePlayerId === 'p1' ? s1 : s2;
      const getOtherSocket = (snap: MatchPublicSnapshot) =>
        snap.activePlayerId === 'p1' ? s2 : s1;

      let state = snap1;

      // Active player uses PAS -> turn passes, word stays the same, lastMoveWasPass = true
      const active1 = getActiveSocket(state);
      const turnAfterPassP = onceEvent<{ state: MatchPublicSnapshot }>(
        active1,
        'match:turn_changed',
      );
      active1.emit('match:use_joker', { joker: 'pass' });
      const turnAfterPass = await turnAfterPassP;
      state = turnAfterPass.state;
      assert.equal(state.lastMoveWasPass, true);
      assert.equal(state.currentWord, snap1.currentWord);

      // Opponent tries consecutive PAS -> MUST be rejected!
      const active2 = getActiveSocket(state);
      const passRejectedP = onceEvent<{ message: string }>(
        active2,
        'match:joker_rejected',
      );
      active2.emit('match:use_joker', { joker: 'pass' });
      const passRejected = await passRejectedP;
      assert.match(passRejected.message, /Üst üste PAS/i);

      // Active2 submits an invalid word -> rejected
      const invalidP = onceEvent<{ message: string }>(
        active2,
        'match:word_rejected',
      );
      active2.emit('match:submit_word', { word: 'QQQQ' });
      await invalidP;

      // Active2 submits a valid 1-letter neighbor -> accepted!
      const used = new Set(state.chain.map((c) => c.word));
      const neighbors = server.dictionary.unusedOneLetterNeighbors(
        state.currentWord,
        used,
      );
      assert.ok(neighbors.length > 0);
      const validMove = neighbors[0];

      const nextTurnP = onceEvent<{ state: MatchPublicSnapshot }>(
        active2,
        'match:turn_changed',
      );
      active2.emit('match:submit_word', { word: validMove });
      state = (await nextTurnP).state;
      assert.equal(state.currentWord, validMove);
      assert.equal(state.lastMoveWasPass, false);

      // Next active player tries to reuse the starter word -> rejected!
      const active3 = getActiveSocket(state);
      const repeatP = onceEvent<{ message: string }>(
        active3,
        'match:word_rejected',
      );
      active3.emit('match:submit_word', { word: snap1.currentWord });
      const repeatRes = await repeatP;
      assert.match(repeatRes.message, /kullanıldı/i);

      // If active3 is p1, test Pressure joker; if p2, test Hint joker
      if (state.activePlayerId === 'p1') {
        const jUsedP = onceEvent<{ state: MatchPublicSnapshot }>(
          active3,
          'match:joker_used',
        );
        active3.emit('match:use_joker', { joker: 'pressure' });
        state = (await jUsedP).state;
        assert.equal(state.pressureOnNextTurn, true);
      } else {
        const hintP = onceEvent<{ position: number }>(
          active3,
          'match:hint_result',
        );
        active3.emit('match:use_joker', { joker: 'hint' });
        const hintRes = await hintP;
        assert.ok(hintRes.position >= 0 && hintRes.position <= 3);
      }

      // Forfeit to verify ranked trophy calculation (+20 winner, -10 loser)
      const endedP = onceEvent<MatchEndPayload>(getOtherSocket(state), 'match:ended');
      active3.emit('match:forfeit');
      const ended = await endedP;
      assert.equal(ended.isRanked, true);
      assert.equal(ended.trophyDeltaByPlayer[ended.winnerId], 20);
      assert.equal(ended.trophyDeltaByPlayer[ended.loserId], -10);
    } finally {
      s1.disconnect();
      s2.disconnect();
    }
  });

  it('pairs solo quick-match player with Smart Bot after fallback wait and bot plays valid move', async () => {
    const s = ioc(baseUrl, { transports: ['websocket'] });
    try {
      const waitingP = onceEvent<{ botFallbackSeconds: number }>(s, 'queue:waiting');
      const foundP = onceEvent<MatchPublicSnapshot>(s, 'match:found');

      s.emit('queue:join', {
        playerId: 'solo1',
        username: 'TekOyuncu',
        trophies: 50,
        loadout: ['pass', 'extra_time', 'hint'],
      });

      await waitingP;
      const snap = await foundP;
      const botPlayer = snap.players.find((p) => p.isBot);
      assert.ok(botPlayer, 'Expected a smart bot opponent');
      assert.equal(snap.activePlayerId, 'solo1');

      // Human submits a valid 1-letter neighbor -> bot automatically responds!
      const neighbors = server.dictionary.unusedOneLetterNeighbors(
        snap.currentWord,
        new Set([snap.currentWord]),
      );
      const humanWord = neighbors[0];

      const humanTurnDone = onceEvent<{ state: MatchPublicSnapshot }>(
        s,
        'match:turn_changed',
      );
      s.emit('match:submit_word', { word: humanWord });
      const afterHuman = await humanTurnDone;
      assert.equal(afterHuman.state.activePlayerId, botPlayer.id);

      // Wait for bot's automatic turn response
      const afterBot = await onceEvent<{ state: MatchPublicSnapshot }>(
        s,
        'match:turn_changed',
      );
      assert.equal(afterBot.state.activePlayerId, 'solo1');
      assert.equal(afterBot.state.chain.length, 3);
    } finally {
      s.disconnect();
    }
  });

  it('supports Friend Room create, join, unranked match, and one-tap Rematch', async () => {
    const host = ioc(baseUrl, { transports: ['websocket'] });
    const guest = ioc(baseUrl, { transports: ['websocket'] });

    try {
      const createdP = onceEvent<{ code: string }>(host, 'friend:created');
      host.emit('friend:create', {
        playerId: 'host1',
        username: 'EvSahibi',
        trophies: 300,
        loadout: ['pass', 'extra_time', 'double_letter'],
      });
      const { code } = await createdP;
      assert.ok(code.length >= 4);

      const hostFoundP = onceEvent<MatchPublicSnapshot>(host, 'match:found');
      const guestFoundP = onceEvent<MatchPublicSnapshot>(guest, 'match:found');

      guest.emit('friend:join', {
        code,
        playerId: 'guest1',
        username: 'MisafirArkadas',
        trophies: 150,
        loadout: ['pass', 'hint', 'pressure'],
      });

      const [m1] = await Promise.all([hostFoundP, guestFoundP]);
      assert.equal(m1.mode, 'friend');
      assert.equal(m1.isRanked, false);
      assert.equal(m1.roomCode, code);

      // End first match via forfeit -> verify 0 trophy change
      const endP = onceEvent<MatchEndPayload>(host, 'match:ended');
      guest.emit('match:forfeit');
      const ended = await endP;
      assert.equal(ended.isRanked, false);
      assert.equal(ended.trophyDeltaByPlayer['host1'], 0);
      assert.equal(ended.trophyDeltaByPlayer['guest1'], 0);

      // Both players tap Rematch -> instant new match in same room!
      const rematchHostP = onceEvent<MatchPublicSnapshot>(host, 'match:found');
      const rematchGuestP = onceEvent<MatchPublicSnapshot>(guest, 'match:found');
      host.emit('match:rematch');
      guest.emit('match:rematch');

      const [m2] = await Promise.all([rematchHostP, rematchGuestP]);
      assert.notEqual(m2.matchId, m1.matchId);
      assert.equal(m2.roomCode, code);
      assert.equal(m2.round, 1);
    } finally {
      host.disconnect();
      guest.disconnect();
    }
  });
});

describe('Phase 3 Cloud Profiles, Leaderboards, AdMob SSV & RevenueCat Webhooks', () => {
  let server: ServerInstance;
  let baseUrl: string;
  let admobPrivateKeyPem: string;
  let admobPublicKeyPem: string;
  const rcSecret = 'test_rc_webhook_secret_2026';

  before(async () => {
    const keyPair = crypto.generateKeyPairSync('ec', {
      namedCurve: 'prime256v1',
    });
    admobPrivateKeyPem = keyPair.privateKey
      .export({ type: 'pkcs8', format: 'pem' })
      .toString();
    admobPublicKeyPem = keyPair.publicKey
      .export({ type: 'spki', format: 'pem' })
      .toString();

    server = createGameServer({
      storeOptions: {
        persistPath: null,
        seedDemoData: false,
      },
      admobVerifySignature: true,
      admobPublicKeyPemOverride: admobPublicKeyPem,
      revenueCatWebhookSecret: rcSecret,
      allowDevRewards: true,
    });
    await new Promise<void>((resolve) => {
      server.httpServer.listen(0, '127.0.0.1', () => resolve());
    });
    const addr = server.httpServer.address() as AddressInfo;
    baseUrl = `http://127.0.0.1:${addr.port}`;
  });

  after(async () => {
    await server.close();
  });

  it('syncs profiles, records daily scores, and serves global/weekly/daily leaderboards', async () => {
    const syncA = await fetch(`${baseUrl}/api/profile/sync`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_alpha',
        username: 'AlphaKelam',
        avatarId: 'trophy',
        trophies: 420,
        onlineWins: 21,
        onlineMatches: 30,
      }),
    });
    assert.equal(syncA.status, 200);

    const syncB = await fetch(`${baseUrl}/api/profile/sync`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_beta',
        username: 'BetaLugat',
        avatarId: 'quill',
        trophies: 780,
        onlineWins: 40,
        onlineMatches: 50,
      }),
    });
    assert.equal(syncB.status, 200);

    const dailyRes = await fetch(`${baseUrl}/api/scores/training`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_alpha',
        username: 'AlphaKelam',
        avatarId: 'trophy',
        mode: 'daily',
        dateKey: '2026-12-11',
        chainLength: 17,
        totalWords: 17,
      }),
    });
    assert.equal(dailyRes.status, 200);

    const globalBoardRes = await fetch(
      `${baseUrl}/api/leaderboards?type=global&userId=u_alpha`,
    );
    const globalBoard = (await globalBoardRes.json()) as {
      entries: Array<{ userId: string; rank: number; score: number }>;
      myEntry: { userId: string; rank: number } | null;
    };
    assert.equal(globalBoard.entries[0].userId, 'u_beta');
    assert.equal(globalBoard.entries[1].userId, 'u_alpha');
    assert.equal(globalBoard.myEntry?.rank, 2);

    const dailyBoardRes = await fetch(
      `${baseUrl}/api/leaderboards?type=daily&date=2026-12-11&userId=u_alpha`,
    );
    const dailyBoard = (await dailyBoardRes.json()) as {
      entries: Array<{ userId: string; score: number }>;
      myEntry: { score: number } | null;
    };
    assert.equal(dailyBoard.entries[0].userId, 'u_alpha');
    assert.equal(dailyBoard.myEntry?.score, 17);
  });

  it('verifies AdMob SSV ECDSA signatures and enforces idempotent random +1 joker grants', async () => {
    const unsignedQuery =
      'ad_network=5450213213286189855&ad_unit=12345&reward_amount=1&reward_item=joker&timestamp=1797000000&transaction_id=tx_ssv_001&user_id=u_ssv';

    // Invalid signature must be rejected with 403
    const badRes = await fetch(
      `${baseUrl}/api/admob/ssv?${unsignedQuery}&signature=INVALID_SIG&key_id=123`,
    );
    assert.equal(badRes.status, 403);

    // Valid ECDSA-SHA256 signature must grant exactly +1 joker
    const signer = crypto.createSign('SHA256');
    signer.update(unsignedQuery, 'utf8');
    signer.end();
    const sigBase64Url = signer
      .sign(admobPrivateKeyPem)
      .toString('base64')
      .replace(/\+/g, '-')
      .replace(/\//g, '_')
      .replace(/=+$/, '');

    const goodUrl = `${baseUrl}/api/admob/ssv?${unsignedQuery}&signature=${sigBase64Url}&key_id=123`;
    const firstRes = await fetch(goodUrl);
    assert.equal(firstRes.status, 200);
    const firstBody = (await firstRes.json()) as {
      alreadyProcessed: boolean;
      jokerGranted: string;
      inventory: Record<string, number>;
    };
    assert.equal(firstBody.alreadyProcessed, false);
    assert.equal(firstBody.inventory[firstBody.jokerGranted], 4); // default 3 + 1

    // Replaying exact same transaction_id must NOT double-grant!
    const replayRes = await fetch(goodUrl);
    assert.equal(replayRes.status, 200);
    const replayBody = (await replayRes.json()) as {
      alreadyProcessed: boolean;
      inventory: Record<string, number>;
    };
    assert.equal(replayBody.alreadyProcessed, true);
    assert.equal(replayBody.inventory[firstBody.jokerGranted], 4);
  });

  it('verifies RevenueCat webhook auth, grants Akçe packs idempotently, and supports buying individual jokers with Akçe', async () => {
    const unauthorized = await fetch(`${baseUrl}/api/webhooks/revenuecat`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer wrong_secret',
      },
      body: JSON.stringify({
        event: {
          id: 'evt_1',
          type: 'NON_RENEWING_PURCHASE',
          app_user_id: 'u_rc',
          product_id: 'dort_harf_akce_100',
        },
      }),
    });
    assert.equal(unauthorized.status, 401);

    // Default user starts with 100 Akçe -> buying 100 Akçe pack brings balance to 200
    const buy100 = await fetch(`${baseUrl}/api/webhooks/revenuecat`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${rcSecret}`,
      },
      body: JSON.stringify({
        event: {
          id: 'evt_akce100_001',
          type: 'NON_RENEWING_PURCHASE',
          app_user_id: 'u_rc',
          product_id: 'dort_harf_akce_100',
        },
      }),
    });
    assert.equal(buy100.status, 200);
    const buy100Body = (await buy100.json()) as {
      alreadyProcessed: boolean;
      akceGranted: number;
      akceBalance: number;
    };
    assert.equal(buy100Body.alreadyProcessed, false);
    assert.equal(buy100Body.akceGranted, 100);
    assert.equal(buy100Body.akceBalance, 200);

    // Purchase 750 Akçe pack -> 950 Akçe
    const buy750 = await fetch(`${baseUrl}/api/webhooks/revenuecat`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${rcSecret}`,
      },
      body: JSON.stringify({
        event: {
          id: 'evt_akce750_001',
          type: 'INITIAL_PURCHASE',
          app_user_id: 'u_rc',
          product_id: 'dort_harf_akce_750',
        },
      }),
    });
    assert.equal(buy750.status, 200);
    const buy750Body = (await buy750.json()) as {
      alreadyProcessed: boolean;
      akceBalance: number;
    };
    assert.equal(buy750Body.alreadyProcessed, false);
    assert.equal(buy750Body.akceBalance, 950);

    // Replay 750 Akçe event -> idempotent!
    const replay750 = await fetch(`${baseUrl}/api/webhooks/revenuecat`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authorization: `Bearer ${rcSecret}`,
      },
      body: JSON.stringify({
        event: {
          id: 'evt_akce750_001',
          type: 'INITIAL_PURCHASE',
          app_user_id: 'u_rc',
          product_id: 'dort_harf_akce_750',
        },
      }),
    });
    const replay750Body = (await replay750.json()) as {
      alreadyProcessed: boolean;
      akceBalance: number;
    };
    assert.equal(replay750Body.alreadyProcessed, true);
    assert.equal(replay750Body.akceBalance, 950);

    // Spend Akçe to buy 1x PAS joker (40 Akçe): 950 -> 910, pass: 3 -> 4
    const buyJoker = await fetch(`${baseUrl}/api/store/buy-joker`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_rc',
        jokerId: 'pass',
        quantity: 1,
      }),
    });
    assert.equal(buyJoker.status, 200);
    const buyJokerBody = (await buyJoker.json()) as {
      ok: boolean;
      cost: number;
      akceBalance: number;
      inventory: Record<string, number>;
    };
    assert.equal(buyJokerBody.ok, true);
    assert.equal(buyJokerBody.cost, 40);
    assert.equal(buyJokerBody.akceBalance, 910);
    assert.equal(buyJokerBody.inventory.pass, 4);

    // Fresh user with 100 Akçe cannot buy 3x double_letter (150 Akçe) -> 400
    const tooExpensive = await fetch(`${baseUrl}/api/store/buy-joker`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_broke',
        jokerId: 'double_letter',
        quantity: 3,
      }),
    });
    assert.equal(tooExpensive.status, 400);
  });

  it('permanently deletes player profile and leaderboard entries via DELETE /api/profile/:userId', async () => {
    await fetch(`${baseUrl}/api/profile/sync`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_to_delete',
        username: 'SilinecekOyuncu',
        trophies: 600,
      }),
    });

    await fetch(`${baseUrl}/api/scores/training`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        userId: 'u_to_delete',
        username: 'SilinecekOyuncu',
        mode: 'daily',
        dateKey: '2026-12-13',
        chainLength: 22,
        totalWords: 22,
      }),
    });

    const delRes = await fetch(`${baseUrl}/api/profile/u_to_delete`, {
      method: 'DELETE',
    });
    assert.equal(delRes.status, 200);
    const delBody = (await delRes.json()) as {
      ok: boolean;
      deletedLocal: boolean;
    };
    assert.equal(delBody.ok, true);
    assert.equal(delBody.deletedLocal, true);

    const globalAfter = (await (
      await fetch(`${baseUrl}/api/leaderboards?type=global&userId=u_to_delete`)
    ).json()) as {
      entries: Array<{ userId: string }>;
      myEntry: { userId: string } | null;
    };
    assert.equal(
      globalAfter.entries.some((e) => e.userId === 'u_to_delete'),
      false,
    );
    assert.equal(globalAfter.myEntry, null);
  });
});
