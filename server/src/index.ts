import crypto from 'crypto';
import http from 'http';
import cors from 'cors';
import express from 'express';
import { Server } from 'socket.io';
import { ServerDictionary } from './dictionary';
import { GameManager, GameManagerConfig } from './gameManager';
import {
  AKCE_PACKS,
  findAkcePack,
  JOKER_AKCE_PRICES,
  pickRandomJoker,
  RevenueCatWebhookPayload,
  verifyAdMobSsvSignature,
  verifyRevenueCatAuthHeader,
} from './monetization';
import {
  DataStore,
  DataStoreOptions,
  LeaderboardKind,
  todayDateKey,
} from './store';
import { ALL_JOKERS, JokerId } from './types';

export interface ServerInstance {
  httpServer: http.Server;
  io: Server;
  manager: GameManager;
  dictionary: ServerDictionary;
  store: DataStore;
  close: () => Promise<void>;
}

export interface CreateServerOptions {
  dictPath?: string;
  config?: GameManagerConfig;
  storeOptions?: DataStoreOptions;
  admobVerifySignature?: boolean;
  admobPublicKeyPemOverride?: string;
  revenueCatWebhookSecret?: string;
  allowDevRewards?: boolean;
}

export function createGameServer(
  options?: CreateServerOptions,
): ServerInstance {
  const app = express();
  app.use(cors());
  app.use(express.json());

  const dictionary = new ServerDictionary(options?.dictPath);
  const store = new DataStore(options?.storeOptions);
  const httpServer = http.createServer(app);
  const io = new Server(httpServer, {
    cors: {
      origin: '*',
      methods: ['GET', 'POST'],
    },
  });

  const admobVerifySignature =
    options?.admobVerifySignature ??
    process.env.ADMOB_VERIFY_SIGNATURE === 'true';
  const revenueCatWebhookSecret =
    options?.revenueCatWebhookSecret ??
    process.env.REVENUECAT_WEBHOOK_SECRET ??
    '';
  const allowDevRewards =
    options?.allowDevRewards ??
    (process.env.ALLOW_DEV_REWARDS !== 'false' &&
      process.env.NODE_ENV !== 'production');

  const manager = new GameManager(io, dictionary, {
    ...options?.config,
    onMatchEnded: async (payload, players) => {
      await store.recordOnlineMatchResult(payload, players);
      if (options?.config?.onMatchEnded) {
        await options.config.onMatchEnded(payload, players);
      }
    },
  });

  app.get('/health', (_req, res) => {
    res.json({
      status: 'ok',
      service: 'dort-harf-server',
      storageMode: store.isSupabaseConfigured ? 'supabase' : 'local',
      lastSupabaseError: store.lastSupabaseError,
      ...manager.stats,
    });
  });

  // --- Profile & Progress Sync ---
  app.post('/api/profile/sync', async (req, res) => {
    try {
      const body = req.body ?? {};
      const userId = typeof body.userId === 'string' ? body.userId.trim() : '';
      if (!userId) {
        res.status(400).json({ error: 'userId is required' });
        return;
      }

      const profile = await store.syncProfile({
        userId,
        username: typeof body.username === 'string' ? body.username : undefined,
        avatarId: typeof body.avatarId === 'string' ? body.avatarId : undefined,
        akce: typeof body.akce === 'number' ? body.akce : undefined,
        trophies: typeof body.trophies === 'number' ? body.trophies : undefined,
        onlineWins:
          typeof body.onlineWins === 'number' ? body.onlineWins : undefined,
        onlineMatches:
          typeof body.onlineMatches === 'number'
            ? body.onlineMatches
            : undefined,
        bestFreeChain:
          typeof body.bestFreeChain === 'number'
            ? body.bestFreeChain
            : undefined,
        totalWordsProduced:
          typeof body.totalWordsProduced === 'number'
            ? body.totalWordsProduced
            : undefined,
        jokers:
          body.jokers && typeof body.jokers === 'object'
            ? body.jokers
            : undefined,
        dailyDateKey:
          typeof body.dailyDateKey === 'string' ? body.dailyDateKey : undefined,
        dailyBestChain:
          typeof body.dailyBestChain === 'number'
            ? body.dailyBestChain
            : undefined,
        weekKey: typeof body.weekKey === 'string' ? body.weekKey : undefined,
        weeklyTrophies:
          typeof body.weeklyTrophies === 'number'
            ? body.weeklyTrophies
            : undefined,
        weeklyWins:
          typeof body.weeklyWins === 'number' ? body.weeklyWins : undefined,
        weeklyMatches:
          typeof body.weeklyMatches === 'number'
            ? body.weeklyMatches
            : undefined,
      });

      res.json({
        ok: true,
        source: store.isSupabaseConfigured ? 'supabase' : 'local',
        profile,
      });
    } catch (err) {
      console.error('[API] /api/profile/sync error:', err);
      res.status(500).json({ error: 'Failed to sync profile' });
    }
  });

  // --- Antreman & Günün Kelimesi Score Submission ---
  app.post('/api/scores/training', async (req, res) => {
    try {
      const body = req.body ?? {};
      const userId = typeof body.userId === 'string' ? body.userId.trim() : '';
      const mode = body.mode === 'daily' ? 'daily' : 'free';
      if (!userId) {
        res.status(400).json({ error: 'userId is required' });
        return;
      }

      const profile = await store.recordTrainingScore({
        userId,
        username:
          typeof body.username === 'string' ? body.username : 'Misafir',
        avatarId:
          typeof body.avatarId === 'string' ? body.avatarId : undefined,
        mode,
        dateKey:
          typeof body.dateKey === 'string' && body.dateKey.trim()
            ? body.dateKey.trim()
            : todayDateKey(),
        chainLength: Number(body.chainLength ?? 0),
        totalWords: Number(body.totalWords ?? 0),
      });

      res.json({ ok: true, profile });
    } catch (err) {
      console.error('[API] /api/scores/training error:', err);
      res.status(500).json({ error: 'Failed to record training score' });
    }
  });

  // --- Leaderboards (Global / Weekly / Daily Word) ---
  app.get('/api/leaderboards', async (req, res) => {
    try {
      const rawType = String(req.query.type ?? 'global').toLowerCase();
      const kind: LeaderboardKind =
        rawType === 'weekly' || rawType === 'daily' ? rawType : 'global';
      const dateKey =
        typeof req.query.date === 'string' && req.query.date.trim()
          ? req.query.date.trim()
          : undefined;
      const userId =
        typeof req.query.userId === 'string' && req.query.userId.trim()
          ? req.query.userId.trim()
          : undefined;
      const limit = req.query.limit ? Number(req.query.limit) : 50;

      const board = await store.getLeaderboard(kind, {
        dateKey,
        userId,
        limit: Number.isFinite(limit) ? limit : 50,
      });

      res.json(board);
    } catch (err) {
      console.error('[API] /api/leaderboards error:', err);
      res.status(500).json({ error: 'Failed to fetch leaderboard' });
    }
  });

  // --- Akçe Packs & Individual Joker Prices Catalog ---
  app.get('/api/store/packs', (_req, res) => {
    res.json({
      akcePacks: AKCE_PACKS,
      jokerPrices: JOKER_AKCE_PRICES,
      devRewardsEnabled: allowDevRewards,
    });
  });

  // --- Google AdMob Server-Side Verification (SSV) Callback ---
  app.get('/api/admob/ssv', async (req, res) => {
    try {
      const userId = String(req.query.user_id ?? '').trim();
      const transactionId = String(req.query.transaction_id ?? '').trim();
      const signature = String(req.query.signature ?? '').trim();
      const keyId = String(req.query.key_id ?? '').trim();

      if (!userId || !transactionId) {
        res.status(400).json({ error: 'Missing user_id or transaction_id' });
        return;
      }

      if (admobVerifySignature) {
        const rawUrl = req.originalUrl ?? '';
        const qIndex = rawUrl.indexOf('?');
        const rawQuery = qIndex >= 0 ? rawUrl.slice(qIndex + 1) : '';
        const valid = await verifyAdMobSsvSignature({
          rawQueryString: rawQuery,
          signature,
          keyId,
          publicKeyPemOverride: options?.admobPublicKeyPemOverride,
        });
        if (!valid) {
          res.status(403).json({ error: 'Invalid AdMob SSV signature' });
          return;
        }
      }

      const joker = pickRandomJoker(transactionId);
      const claim = await store.claimRewardTransaction({
        transactionId,
        provider: 'admob_ssv',
        userId,
        deltas: { [joker]: 1 },
      });

      res.json({
        ok: true,
        jokerGranted: Object.keys(claim.granted)[0] ?? joker,
        ...claim,
      });
    } catch (err) {
      console.error('[API] /api/admob/ssv error:', err);
      res.status(500).json({ error: 'SSV processing error' });
    }
  });

  // --- Dev / Web Simulated Rewarded Ad Claim (uses identical idempotent ledger) ---
  app.post('/api/rewards/admob/dev-claim', async (req, res) => {
    if (!allowDevRewards) {
      res.status(403).json({ error: 'Dev reward claims are disabled' });
      return;
    }
    try {
      const body = req.body ?? {};
      const userId = typeof body.userId === 'string' ? body.userId.trim() : '';
      if (!userId) {
        res.status(400).json({ error: 'userId is required' });
        return;
      }
      const txId =
        typeof body.transactionId === 'string' && body.transactionId.trim()
          ? body.transactionId.trim()
          : `dev_ad_${Date.now()}_${crypto.randomBytes(4).toString('hex')}`;

      const joker = pickRandomJoker();
      const claim = await store.claimRewardTransaction({
        transactionId: txId,
        provider: 'dev_reward',
        userId,
        deltas: { [joker]: 1 },
      });

      res.json({
        ok: true,
        jokerGranted: Object.keys(claim.granted)[0] ?? joker,
        ...claim,
      });
    } catch (err) {
      console.error('[API] /api/rewards/admob/dev-claim error:', err);
      res.status(500).json({ error: 'Failed to claim dev reward' });
    }
  });

  // --- RevenueCat Webhook (4 Oyun Akçesi Packs) ---
  app.post('/api/webhooks/revenuecat', async (req, res) => {
    try {
      const authOk = verifyRevenueCatAuthHeader(
        req.header('authorization'),
        revenueCatWebhookSecret,
      );
      if (!authOk) {
        res.status(401).json({ error: 'Unauthorized webhook' });
        return;
      }

      const payload = (req.body ?? {}) as RevenueCatWebhookPayload;
      const event = payload.event;
      if (!event || !event.id || !event.app_user_id || !event.product_id) {
        res.status(400).json({ error: 'Malformed RevenueCat event payload' });
        return;
      }

      const grantableTypes = new Set([
        'INITIAL_PURCHASE',
        'NON_RENEWING_PURCHASE',
        'TEST',
      ]);
      if (!event.type || !grantableTypes.has(event.type)) {
        res.json({ ok: true, ignored: true, reason: `event_type:${event.type}` });
        return;
      }

      const pack = findAkcePack(event.product_id);
      if (!pack) {
        res.status(400).json({ error: `Unknown product_id: ${event.product_id}` });
        return;
      }

      const claim = await store.claimRewardTransaction({
        transactionId: `rc_${event.id}`,
        provider: 'revenuecat',
        userId: event.app_user_id,
        akceDelta: pack.akceAmount,
      });

      res.json({
        ok: true,
        packId: pack.id,
        packTitle: pack.title,
        ...claim,
      });
    } catch (err) {
      console.error('[API] /api/webhooks/revenuecat error:', err);
      res.status(500).json({ error: 'Webhook processing error' });
    }
  });

  // --- Dev / Web Akçe Pack Purchase Simulation ---
  app.post('/api/store/dev-purchase', async (req, res) => {
    if (!allowDevRewards) {
      res.status(403).json({ error: 'Dev purchases are disabled' });
      return;
    }
    try {
      const body = req.body ?? {};
      const userId = typeof body.userId === 'string' ? body.userId.trim() : '';
      const productId =
        typeof body.productId === 'string' ? body.productId.trim() : '';
      const pack = findAkcePack(productId);
      if (!userId || !pack) {
        res.status(400).json({ error: 'Valid userId and productId required' });
        return;
      }

      const txId =
        typeof body.transactionId === 'string' && body.transactionId.trim()
          ? body.transactionId.trim()
          : `dev_rc_${Date.now()}_${crypto.randomBytes(4).toString('hex')}`;

      const claim = await store.claimRewardTransaction({
        transactionId: txId,
        provider: 'dev_reward',
        userId,
        akceDelta: pack.akceAmount,
      });

      res.json({
        ok: true,
        packId: pack.id,
        packTitle: pack.title,
        ...claim,
      });
    } catch (err) {
      console.error('[API] /api/store/dev-purchase error:', err);
      res.status(500).json({ error: 'Dev purchase failed' });
    }
  });

  // --- Buy Individual Joker with Oyun Akçesi ---
  app.post('/api/store/buy-joker', async (req, res) => {
    try {
      const body = req.body ?? {};
      const userId = typeof body.userId === 'string' ? body.userId.trim() : '';
      const rawJokerId =
        typeof body.jokerId === 'string' ? body.jokerId.trim() : '';
      const quantity = Number(body.quantity ?? 1);

      if (
        !userId ||
        !(ALL_JOKERS as readonly string[]).includes(rawJokerId)
      ) {
        res.status(400).json({ error: 'Valid userId and jokerId required' });
        return;
      }

      const jokerId = rawJokerId as JokerId;
      const unitPrice = JOKER_AKCE_PRICES[jokerId];
      const result = await store.buyJokerWithAkce({
        userId,
        jokerId,
        quantity: Number.isFinite(quantity) ? quantity : 1,
        unitPrice,
      });

      if (!result.ok) {
        res.status(400).json(result);
        return;
      }
      res.json(result);
    } catch (err) {
      console.error('[API] /api/store/buy-joker error:', err);
      res.status(500).json({ error: 'Failed to purchase joker' });
    }
  });

  // --- Permanent Account & Data Deletion (App Store / Google Play / KVKK) ---
  app.delete('/api/profile/:userId', async (req, res) => {
    try {
      const userId = String(req.params.userId ?? '').trim();
      if (!userId) {
        res.status(400).json({ error: 'userId is required' });
        return;
      }
      const outcome = await store.deleteProfile(userId);
      res.json(outcome);
    } catch (err) {
      console.error('[API] DELETE /api/profile/:userId error:', err);
      res.status(500).json({ error: 'Failed to delete profile' });
    }
  });

  io.on('connection', (socket) => {
    manager.handleConnection(socket);
  });

  return {
    httpServer,
    io,
    manager,
    dictionary,
    store,
    close: async () => {
      manager.dispose();
      await new Promise<void>((resolve) => io.close(() => resolve()));
      if (httpServer.listening) {
        await new Promise<void>((resolve) => httpServer.close(() => resolve()));
      }
    },
  };
}

if (require.main === module) {
  const port = Number(process.env.PORT ?? 3001);
  const server = createGameServer();
  server.httpServer.listen(port, () => {
    console.log(
      `[Dört Harf Server] Listening on http://localhost:${port} (${server.dictionary.words.size} TDK words loaded, store=${server.store.isSupabaseConfigured ? 'supabase' : 'local'})`,
    );
  });
}
