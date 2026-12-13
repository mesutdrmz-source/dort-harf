import { Server, Socket } from 'socket.io';
import { createSmartBot, decideBotMove, rankNameFromTrophies } from './bot';
import { diffCount, ServerDictionary, toUpperTr } from './dictionary';
import {
  ALL_JOKERS,
  ChainEntry,
  JokerId,
  MatchEndPayload,
  MatchEndReason,
  MatchMode,
  MatchPublicSnapshot,
  PlayerMatchState,
} from './types';

export interface GameManagerConfig {
  botWaitMs?: number; // Default 7000ms (7th second smart bot!)
  disconnectGraceMs?: number; // Default 8000ms
  baseTurnSeconds?: number; // Default 15s -> scales down to 10s
  minTurnSeconds?: number; // Default 10s
  fastBotMoves?: boolean; // For automated tests
  onMatchEnded?: (
    payload: MatchEndPayload,
    players: [PlayerMatchState, PlayerMatchState],
  ) => void | Promise<void>;
}

interface QueueEntry {
  socket: Socket;
  playerId: string;
  username: string;
  trophies: number;
  loadout: JokerId[];
  botTimer: NodeJS.Timeout;
}

interface FriendRoom {
  code: string;
  host: {
    socket: Socket;
    playerId: string;
    username: string;
    trophies: number;
    loadout: JokerId[];
  };
  guest?: {
    socket: Socket;
    playerId: string;
    username: string;
    trophies: number;
    loadout: JokerId[];
  };
  activeMatchId: string | null;
  rematchVotes: Set<string>;
}

interface ActiveMatch {
  id: string;
  mode: MatchMode;
  roomCode: string | null;
  isRanked: boolean;
  players: [PlayerMatchState, PlayerMatchState];
  activeIndex: 0 | 1;
  round: number;
  turnDurationSeconds: number;
  turnEndsAtMs: number;
  chain: ChainEntry[];
  usedWords: Set<string>;
  lastMoveWasPass: boolean;
  pressureOnNextTurn: boolean;
  finished: boolean;
  turnTimer: NodeJS.Timeout | null;
  botTimer: NodeJS.Timeout | null;
  disconnectTimers: Map<string, NodeJS.Timeout>;
}

function sanitizeLoadout(raw: unknown): JokerId[] {
  if (!Array.isArray(raw)) return ['pass', 'extra_time', 'double_letter'];
  const valid: JokerId[] = [];
  for (const item of raw) {
    if (
      typeof item === 'string' &&
      (ALL_JOKERS as readonly string[]).includes(item) &&
      !valid.includes(item as JokerId)
    ) {
      valid.push(item as JokerId);
    }
    if (valid.length >= 3) break;
  }
  return valid;
}

export class GameManager {
  private readonly io: Server;
  private readonly dictionary: ServerDictionary;
  private readonly config: Required<Omit<GameManagerConfig, 'onMatchEnded'>>;
  private readonly onMatchEnded?: GameManagerConfig['onMatchEnded'];

  private readonly queue: QueueEntry[] = [];
  private readonly friendRooms = new Map<string, FriendRoom>();
  private readonly matches = new Map<string, ActiveMatch>();
  private readonly socketToMatchId = new Map<string, string>();
  private readonly socketToFriendCode = new Map<string, string>();

  constructor(
    io: Server,
    dictionary: ServerDictionary,
    config: GameManagerConfig = {},
  ) {
    this.io = io;
    this.dictionary = dictionary;
    this.config = {
      botWaitMs: config.botWaitMs ?? 7000,
      disconnectGraceMs: config.disconnectGraceMs ?? 8000,
      baseTurnSeconds: config.baseTurnSeconds ?? 15,
      minTurnSeconds: config.minTurnSeconds ?? 10,
      fastBotMoves: config.fastBotMoves ?? false,
    };
    this.onMatchEnded = config.onMatchEnded;
  }

  get stats() {
    return {
      words: this.dictionary.words.size,
      starters: this.dictionary.starters.length,
      queueSize: this.queue.length,
      activeMatches: this.matches.size,
      friendRooms: this.friendRooms.size,
    };
  }

  /**
   * Computes turn duration: starts at 15s and ramps down to 10s as rounds progress.
   */
  computeTurnSeconds(round: number, applyPressure: boolean): number {
    // Rounds 1-3: 15s, 4-6: 14s, 7-9: 13s, 10-12: 12s, 13-15: 11s, 16+: 10s
    const stepDown = Math.floor((round - 1) / 3);
    const normal = Math.max(
      this.config.minTurnSeconds,
      this.config.baseTurnSeconds - stepDown,
    );
    if (applyPressure) {
      return Math.max(6, normal - 4);
    }
    return normal;
  }

  handleConnection(socket: Socket): void {
    socket.on('queue:join', (payload) => this.handleQueueJoin(socket, payload));
    socket.on('queue:leave', () => this.removeFromQueue(socket.id));

    socket.on('friend:create', (payload) =>
      this.handleFriendCreate(socket, payload),
    );
    socket.on('friend:join', (payload) =>
      this.handleFriendJoin(socket, payload),
    );
    socket.on('friend:leave', () => this.handleFriendLeave(socket));

    socket.on('match:submit_word', (payload) =>
      this.handleSubmitWord(socket, payload),
    );
    socket.on('match:use_joker', (payload) =>
      this.handleUseJoker(socket, payload),
    );
    socket.on('match:forfeit', () => this.handleForfeit(socket));
    socket.on('match:rematch', () => this.handleRematchRequest(socket));

    socket.on('disconnect', () => this.handleDisconnect(socket));
  }

  private handleQueueJoin(
    socket: Socket,
    payload: {
      playerId?: string;
      username?: string;
      trophies?: number;
      loadout?: JokerId[];
    },
  ): void {
    this.removeFromQueue(socket.id);
    this.cleanupFinishedSocketMatch(socket.id);

    const playerId = payload?.playerId || socket.id;
    const username = (payload?.username || 'Misafir').trim().slice(0, 18) || 'Misafir';
    const trophies = Math.max(0, Number(payload?.trophies ?? 0) || 0);
    const loadout = sanitizeLoadout(payload?.loadout);

    // Check if another human player is waiting
    const waiting = this.queue.shift();
    if (waiting && waiting.socket.connected && waiting.socket.id !== socket.id) {
      clearTimeout(waiting.botTimer);

      const p1: PlayerMatchState = {
        id: waiting.playerId,
        socketId: waiting.socket.id,
        username: waiting.username,
        trophies: waiting.trophies,
        rankName: rankNameFromTrophies(waiting.trophies),
        isBot: false,
        loadout: waiting.loadout,
        usedJokers: [],
        doubleLetterActive: false,
      };
      const p2: PlayerMatchState = {
        id: playerId,
        socketId: socket.id,
        username,
        trophies,
        rankName: rankNameFromTrophies(trophies),
        isBot: false,
        loadout,
        usedJokers: [],
        doubleLetterActive: false,
      };

      this.startMatch({
        mode: 'quick',
        roomCode: null,
        isRanked: true,
        players: [p1, p2],
      });
      return;
    }

    // Queue the player and start the 7-second Smart Bot fallback timer!
    const botTimer = setTimeout(() => {
      const idx = this.queue.findIndex((q) => q.socket.id === socket.id);
      if (idx === -1) return;
      const [entry] = this.queue.splice(idx, 1);
      if (!entry.socket.connected) return;

      const human: PlayerMatchState = {
        id: entry.playerId,
        socketId: entry.socket.id,
        username: entry.username,
        trophies: entry.trophies,
        rankName: rankNameFromTrophies(entry.trophies),
        isBot: false,
        loadout: entry.loadout,
        usedJokers: [],
        doubleLetterActive: false,
      };
      const bot = createSmartBot(entry.trophies);

      this.startMatch({
        mode: 'quick',
        roomCode: null,
        isRanked: true,
        players: [human, bot],
      });
    }, this.config.botWaitMs);

    this.queue.push({
      socket,
      playerId,
      username,
      trophies,
      loadout,
      botTimer,
    });

    socket.emit('queue:waiting', { botFallbackSeconds: Math.round(this.config.botWaitMs / 1000) });
  }

  private removeFromQueue(socketId: string): void {
    const idx = this.queue.findIndex((q) => q.socket.id === socketId);
    if (idx !== -1) {
      clearTimeout(this.queue[idx].botTimer);
      this.queue.splice(idx, 1);
    }
  }

  private generateFriendCode(): string {
    for (let attempt = 0; attempt < 50; attempt++) {
      const code = String(1000 + Math.floor(Math.random() * 9000));
      if (!this.friendRooms.has(code)) return code;
    }
    return String(100000 + Math.floor(Math.random() * 900000));
  }

  private handleFriendCreate(
    socket: Socket,
    payload: {
      playerId?: string;
      username?: string;
      trophies?: number;
      loadout?: JokerId[];
    },
  ): void {
    this.removeFromQueue(socket.id);
    this.handleFriendLeave(socket);

    const code = this.generateFriendCode();
    const room: FriendRoom = {
      code,
      host: {
        socket,
        playerId: payload?.playerId || socket.id,
        username: (payload?.username || 'Misafir').trim().slice(0, 18) || 'Misafir',
        trophies: Math.max(0, Number(payload?.trophies ?? 0) || 0),
        loadout: sanitizeLoadout(payload?.loadout),
      },
      activeMatchId: null,
      rematchVotes: new Set(),
    };

    this.friendRooms.set(code, room);
    this.socketToFriendCode.set(socket.id, code);
    socket.join(`friend:${code}`);
    socket.emit('friend:created', { code });
  }

  private handleFriendJoin(
    socket: Socket,
    payload: {
      code?: string;
      playerId?: string;
      username?: string;
      trophies?: number;
      loadout?: JokerId[];
    },
  ): void {
    this.removeFromQueue(socket.id);
    const code = String(payload?.code ?? '').trim().toUpperCase();
    const room = this.friendRooms.get(code);

    if (!room) {
      socket.emit('friend:error', {
        message: 'Bu davet koduna ait aktif bir oda bulunamadı.',
      });
      return;
    }

    if (room.guest || room.activeMatchId) {
      socket.emit('friend:error', {
        message: 'Bu oda şu anda dolu.',
      });
      return;
    }

    if (room.host.socket.id === socket.id) {
      socket.emit('friend:error', {
        message: 'Kendi açtığın odaya tekrar katılamazsın.',
      });
      return;
    }

    room.guest = {
      socket,
      playerId: payload?.playerId || socket.id,
      username: (payload?.username || 'Misafir').trim().slice(0, 18) || 'Misafir',
      trophies: Math.max(0, Number(payload?.trophies ?? 0) || 0),
      loadout: sanitizeLoadout(payload?.loadout),
    };
    this.socketToFriendCode.set(socket.id, code);
    socket.join(`friend:${code}`);

    const p1: PlayerMatchState = {
      id: room.host.playerId,
      socketId: room.host.socket.id,
      username: room.host.username,
      trophies: room.host.trophies,
      rankName: rankNameFromTrophies(room.host.trophies),
      isBot: false,
      loadout: room.host.loadout,
      usedJokers: [],
      doubleLetterActive: false,
    };
    const p2: PlayerMatchState = {
      id: room.guest.playerId,
      socketId: room.guest.socket.id,
      username: room.guest.username,
      trophies: room.guest.trophies,
      rankName: rankNameFromTrophies(room.guest.trophies),
      isBot: false,
      loadout: room.guest.loadout,
      usedJokers: [],
      doubleLetterActive: false,
    };

    const match = this.startMatch({
      mode: 'friend',
      roomCode: code,
      isRanked: false, // Friend matches are unranked, jokers ON!
      players: [p1, p2],
    });
    room.activeMatchId = match.id;
  }

  private handleFriendLeave(socket: Socket): void {
    const code = this.socketToFriendCode.get(socket.id);
    if (!code) return;
    this.socketToFriendCode.delete(socket.id);

    const room = this.friendRooms.get(code);
    if (!room) return;

    socket.leave(`friend:${code}`);
    // Notify the other player if present
    const otherSocket =
      room.host.socket.id === socket.id ? room.guest?.socket : room.host.socket;
    if (otherSocket && otherSocket.connected) {
      otherSocket.emit('friend:closed', {
        message: 'Arkadaşın odadan ayrıldı.',
      });
      this.socketToFriendCode.delete(otherSocket.id);
      otherSocket.leave(`friend:${code}`);
    }
    this.friendRooms.delete(code);
  }

  private startMatch(params: {
    mode: MatchMode;
    roomCode: string | null;
    isRanked: boolean;
    players: [PlayerMatchState, PlayerMatchState];
    starterWord?: string;
  }): ActiveMatch {
    const id = `m_${Date.now()}_${Math.floor(Math.random() * 100000)}`;
    const starter = params.starterWord
      ? toUpperTr(params.starterWord)
      : this.dictionary.pickRandomStarter();

    const firstTurnSec = this.computeTurnSeconds(1, false);
    const activeIndex: 0 | 1 =
      params.players[1].isBot ? 0 : (Math.random() < 0.5 ? 0 : 1);

    const match: ActiveMatch = {
      id,
      mode: params.mode,
      roomCode: params.roomCode,
      isRanked: params.isRanked,
      players: params.players,
      activeIndex,
      round: 1,
      turnDurationSeconds: firstTurnSec,
      turnEndsAtMs: Date.now() + firstTurnSec * 1000,
      chain: [{ word: starter, byPlayerId: null, byUsername: null }],
      usedWords: new Set([starter]),
      lastMoveWasPass: false,
      pressureOnNextTurn: false,
      finished: false,
      turnTimer: null,
      botTimer: null,
      disconnectTimers: new Map(),
    };

    this.matches.set(id, match);

    for (const p of match.players) {
      if (p.socketId) {
        this.socketToMatchId.set(p.socketId, id);
        const s = this.io.sockets.sockets.get(p.socketId);
        s?.join(`match:${id}`);
      }
    }

    const snap = this.buildSnapshot(match);
    this.io.to(`match:${id}`).emit('match:found', snap);

    this.scheduleTurnTimer(match);
    this.maybeScheduleBotTurn(match);

    return match;
  }

  private buildSnapshot(match: ActiveMatch): MatchPublicSnapshot {
    const now = Date.now();
    const remaining = Math.max(0, (match.turnEndsAtMs - now) / 1000);
    return {
      matchId: match.id,
      mode: match.mode,
      roomCode: match.roomCode,
      isRanked: match.isRanked,
      round: match.round,
      turnDurationSeconds: match.turnDurationSeconds,
      remainingSeconds: Number(remaining.toFixed(1)),
      turnEndsAtMs: match.turnEndsAtMs,
      activePlayerId: match.players[match.activeIndex].id,
      currentWord: match.chain[match.chain.length - 1].word,
      chain: match.chain,
      lastMoveWasPass: match.lastMoveWasPass,
      pressureOnNextTurn: match.pressureOnNextTurn,
      players: [
        {
          id: match.players[0].id,
          username: match.players[0].username,
          trophies: match.players[0].trophies,
          rankName: match.players[0].rankName,
          isBot: match.players[0].isBot,
          loadout: match.players[0].loadout,
          usedJokers: match.players[0].usedJokers,
          doubleLetterActive: match.players[0].doubleLetterActive,
        },
        {
          id: match.players[1].id,
          username: match.players[1].username,
          trophies: match.players[1].trophies,
          rankName: match.players[1].rankName,
          isBot: match.players[1].isBot,
          loadout: match.players[1].loadout,
          usedJokers: match.players[1].usedJokers,
          doubleLetterActive: match.players[1].doubleLetterActive,
        },
      ],
    };
  }

  private scheduleTurnTimer(match: ActiveMatch): void {
    if (match.turnTimer) clearTimeout(match.turnTimer);
    const msLeft = Math.max(50, match.turnEndsAtMs - Date.now());
    match.turnTimer = setTimeout(() => {
      if (match.finished) return;
      const loser = match.players[match.activeIndex];
      const winner = match.players[match.activeIndex === 0 ? 1 : 0];
      this.endMatch(match, winner.id, loser.id, 'timeout');
    }, msLeft);
  }

  private maybeScheduleBotTurn(match: ActiveMatch): void {
    if (match.botTimer) {
      clearTimeout(match.botTimer);
      match.botTimer = null;
    }
    if (match.finished) return;
    const active = match.players[match.activeIndex];
    if (!active.isBot) return;

    const decision = decideBotMove({
      dictionary: this.dictionary,
      currentWord: match.chain[match.chain.length - 1].word,
      usedWords: match.usedWords,
      round: match.round,
      turnDurationSeconds: match.turnDurationSeconds,
      lastMoveWasPass: match.lastMoveWasPass,
      botState: active,
      fastMode: this.config.fastBotMoves,
    });

    match.botTimer = setTimeout(() => {
      if (match.finished) return;
      if (match.players[match.activeIndex].id !== active.id) return;

      if (decision.action.type === 'word') {
        if (decision.action.useDoubleLetter) {
          active.doubleLetterActive = true;
        }
        this.commitValidWord(
          match,
          active,
          decision.action.word,
          decision.action.useDoubleLetter,
        );
      } else if (decision.action.type === 'pass') {
        this.executePassJoker(match, active);
      }
      // If 'timeout', do nothing and let authoritative turnTimer expire cleanly
    }, decision.delayMs);
  }

  private getMatchAndPlayer(
    socket: Socket,
  ): { match: ActiveMatch; player: PlayerMatchState; playerIdx: 0 | 1 } | null {
    const matchId = this.socketToMatchId.get(socket.id);
    if (!matchId) return null;
    const match = this.matches.get(matchId);
    if (!match || match.finished) return null;

    const idx = match.players.findIndex((p) => p.socketId === socket.id);
    if (idx !== 0 && idx !== 1) return null;
    return { match, player: match.players[idx], playerIdx: idx };
  }

  private handleSubmitWord(
    socket: Socket,
    payload: { word?: string },
  ): void {
    const ctx = this.getMatchAndPlayer(socket);
    if (!ctx) return;
    const { match, player, playerIdx } = ctx;

    if (match.activeIndex !== playerIdx) {
      socket.emit('match:word_rejected', { message: 'Sıra henüz sende değil!' });
      return;
    }

    const candidate = toUpperTr(String(payload?.word ?? '').trim());
    if ([...candidate].length !== 4) {
      socket.emit('match:word_rejected', {
        word: candidate,
        message: 'Kelime 4 harfli olmalıdır!',
      });
      return;
    }

    const currentWord = match.chain[match.chain.length - 1].word;
    const diff = diffCount(currentWord, candidate);
    const expectedDiff = player.doubleLetterActive ? 2 : 1;

    if (diff !== expectedDiff) {
      socket.emit('match:word_rejected', {
        word: candidate,
        message: player.doubleLetterActive
          ? 'Çift Harf ile tam 2 harf değiştirmelisin!'
          : 'Sadece 1 harf değiştirmelisin!',
      });
      return;
    }

    if (match.usedWords.has(candidate)) {
      socket.emit('match:word_rejected', {
        word: candidate,
        message: `"${candidate}" bu maçta kullanıldı!`,
      });
      return;
    }

    if (!this.dictionary.isValidWord(candidate)) {
      socket.emit('match:word_rejected', {
        word: candidate,
        message: `"${candidate}" TDK sözlüğünde yok!`,
      });
      return;
    }

    this.commitValidWord(match, player, candidate, player.doubleLetterActive);
  }

  private commitValidWord(
    match: ActiveMatch,
    player: PlayerMatchState,
    word: string,
    wasDoubleLetter: boolean,
  ): void {
    match.chain.push({
      word,
      byPlayerId: player.id,
      byUsername: player.username,
      wasDoubleLetter,
    });
    match.usedWords.add(word);

    if (wasDoubleLetter) {
      player.doubleLetterActive = false;
      if (!player.usedJokers.includes('double_letter')) {
        player.usedJokers.push('double_letter');
      }
    }

    match.lastMoveWasPass = false;
    this.advanceTurn(match, wasDoubleLetter ? 'double_letter' : null, player.id);
  }

  private handleUseJoker(
    socket: Socket,
    payload: { joker?: JokerId },
  ): void {
    const ctx = this.getMatchAndPlayer(socket);
    if (!ctx) return;
    const { match, player, playerIdx } = ctx;
    const joker = payload?.joker;

    if (!joker || !(ALL_JOKERS as readonly string[]).includes(joker)) return;

    if (match.activeIndex !== playerIdx) {
      socket.emit('match:joker_rejected', {
        joker,
        message: 'Jokerleri sadece kendi sıranda kullanabilirsin!',
      });
      return;
    }

    // Allow toggling double_letter off before committing
    if (joker === 'double_letter' && player.doubleLetterActive) {
      player.doubleLetterActive = false;
      this.io.to(`match:${match.id}`).emit('match:state', this.buildSnapshot(match));
      return;
    }

    if (!player.loadout.includes(joker)) {
      socket.emit('match:joker_rejected', {
        joker,
        message: 'Bu joker maç destende yok!',
      });
      return;
    }

    if (player.usedJokers.includes(joker)) {
      socket.emit('match:joker_rejected', {
        joker,
        message: 'Her joker maçta en fazla 1 kez kullanılır!',
      });
      return;
    }

    switch (joker) {
      case 'pass': {
        if (match.lastMoveWasPass) {
          socket.emit('match:joker_rejected', {
            joker,
            message: 'Üst üste PAS kullanılamaz!',
          });
          return;
        }
        this.executePassJoker(match, player);
        break;
      }

      case 'extra_time': {
        player.usedJokers.push('extra_time');
        match.turnEndsAtMs += 5000;
        match.turnDurationSeconds += 5;
        this.scheduleTurnTimer(match);
        this.io.to(`match:${match.id}`).emit('match:joker_used', {
          playerId: player.id,
          username: player.username,
          joker: 'extra_time',
          message: `${player.username} +5 Saniye jokeri kullandı!`,
          state: this.buildSnapshot(match),
        });
        break;
      }

      case 'double_letter': {
        player.doubleLetterActive = true;
        this.io.to(`match:${match.id}`).emit('match:joker_used', {
          playerId: player.id,
          username: player.username,
          joker: 'double_letter',
          message: `${player.username} Çift Harf modunu açtı!`,
          state: this.buildSnapshot(match),
        });
        break;
      }

      case 'hint': {
        const currentWord = match.chain[match.chain.length - 1].word;
        const pos = this.dictionary.findHintPosition(currentWord, match.usedWords);
        if (pos === null) {
          socket.emit('match:joker_rejected', {
            joker,
            message: 'Tek harfli çıkış kalmadı — PAS veya Çift Harf deneyebilirsin!',
          });
          return;
        }
        player.usedJokers.push('hint');
        // Send exact hint index PRIVATELY to the requesting player
        socket.emit('match:hint_result', { position: pos });
        this.io.to(`match:${match.id}`).emit('match:joker_used', {
          playerId: player.id,
          username: player.username,
          joker: 'hint',
          message: `${player.username} İpucu jokeri kullandı!`,
          state: this.buildSnapshot(match),
        });
        break;
      }

      case 'pressure': {
        player.usedJokers.push('pressure');
        match.pressureOnNextTurn = true;
        this.io.to(`match:${match.id}`).emit('match:joker_used', {
          playerId: player.id,
          username: player.username,
          joker: 'pressure',
          message: `${player.username} BASKI uyguladı! Rakibin sıradaki süresi kısalacak!`,
          state: this.buildSnapshot(match),
        });
        break;
      }
    }
  }

  private executePassJoker(match: ActiveMatch, player: PlayerMatchState): void {
    player.usedJokers.push('pass');
    player.doubleLetterActive = false;
    match.lastMoveWasPass = true;
    this.advanceTurn(match, 'pass', player.id);
  }

  private advanceTurn(
    match: ActiveMatch,
    jokerTriggered: JokerId | null,
    actorId: string,
  ): void {
    match.round += 1;
    match.activeIndex = match.activeIndex === 0 ? 1 : 0;

    const applyPressure = match.pressureOnNextTurn;
    match.pressureOnNextTurn = false;

    const nextSec = this.computeTurnSeconds(match.round, applyPressure);
    match.turnDurationSeconds = nextSec;
    match.turnEndsAtMs = Date.now() + nextSec * 1000;

    this.scheduleTurnTimer(match);

    const state = this.buildSnapshot(match);
    this.io.to(`match:${match.id}`).emit('match:turn_changed', {
      actorId,
      jokerTriggered,
      pressureApplied: applyPressure,
      state,
    });

    this.maybeScheduleBotTurn(match);
  }

  private handleForfeit(socket: Socket): void {
    const ctx = this.getMatchAndPlayer(socket);
    if (!ctx) return;
    const { match, player, playerIdx } = ctx;
    const winner = match.players[playerIdx === 0 ? 1 : 0];
    this.endMatch(match, winner.id, player.id, 'forfeit');
  }

  private handleRematchRequest(socket: Socket): void {
    const code = this.socketToFriendCode.get(socket.id);
    if (!code) return;
    const room = this.friendRooms.get(code);
    if (!room || !room.guest) return;

    const playerId =
      room.host.socket.id === socket.id
        ? room.host.playerId
        : room.guest.playerId;
    room.rematchVotes.add(playerId);

    this.io.to(`friend:${code}`).emit('match:rematch_status', {
      votedPlayerIds: Array.from(room.rematchVotes),
    });

    if (
      room.rematchVotes.has(room.host.playerId) &&
      room.rematchVotes.has(room.guest.playerId)
    ) {
      room.rematchVotes.clear();
      const p1: PlayerMatchState = {
        id: room.host.playerId,
        socketId: room.host.socket.id,
        username: room.host.username,
        trophies: room.host.trophies,
        rankName: rankNameFromTrophies(room.host.trophies),
        isBot: false,
        loadout: room.host.loadout,
        usedJokers: [],
        doubleLetterActive: false,
      };
      const p2: PlayerMatchState = {
        id: room.guest.playerId,
        socketId: room.guest.socket.id,
        username: room.guest.username,
        trophies: room.guest.trophies,
        rankName: rankNameFromTrophies(room.guest.trophies),
        isBot: false,
        loadout: room.guest.loadout,
        usedJokers: [],
        doubleLetterActive: false,
      };
      const match = this.startMatch({
        mode: 'friend',
        roomCode: code,
        isRanked: false,
        players: [p1, p2],
      });
      room.activeMatchId = match.id;
    }
  }

  private handleDisconnect(socket: Socket): void {
    this.removeFromQueue(socket.id);

    const matchId = this.socketToMatchId.get(socket.id);
    if (matchId) {
      const match = this.matches.get(matchId);
      if (match && !match.finished) {
        const idx = match.players.findIndex((p) => p.socketId === socket.id);
        if (idx === 0 || idx === 1) {
          const leaver = match.players[idx];
          const other = match.players[idx === 0 ? 1 : 0];
          leaver.socketId = null;

          // Notify remaining player & start short grace period before forfeit win
          if (other.socketId) {
            this.io.to(other.socketId).emit('match:opponent_disconnected', {
              graceSeconds: Math.round(this.config.disconnectGraceMs / 1000),
            });
          }

          const dt = setTimeout(() => {
            if (!match.finished) {
              this.endMatch(match, other.id, leaver.id, 'disconnect');
            }
          }, this.config.disconnectGraceMs);
          match.disconnectTimers.set(leaver.id, dt);
        }
      }
      this.socketToMatchId.delete(socket.id);
    }

    this.handleFriendLeave(socket);
  }

  private cleanupFinishedSocketMatch(socketId: string): void {
    const prevId = this.socketToMatchId.get(socketId);
    if (!prevId) return;
    const prev = this.matches.get(prevId);
    if (!prev || prev.finished) {
      this.socketToMatchId.delete(socketId);
    }
  }

  private endMatch(
    match: ActiveMatch,
    winnerId: string,
    loserId: string,
    reason: MatchEndReason,
  ): void {
    if (match.finished) return;
    match.finished = true;

    if (match.turnTimer) clearTimeout(match.turnTimer);
    if (match.botTimer) clearTimeout(match.botTimer);
    for (const dt of match.disconnectTimers.values()) clearTimeout(dt);
    match.disconnectTimers.clear();

    const trophyDeltaByPlayer: Record<string, number> = {};
    const newTrophiesByPlayer: Record<string, number> = {};

    for (const p of match.players) {
      if (match.isRanked) {
        const delta = p.id === winnerId ? 20 : -10;
        const nextTrophies = Math.max(0, p.trophies + delta);
        trophyDeltaByPlayer[p.id] = nextTrophies - p.trophies;
        newTrophiesByPlayer[p.id] = nextTrophies;
      } else {
        trophyDeltaByPlayer[p.id] = 0;
        newTrophiesByPlayer[p.id] = p.trophies;
      }
    }

    const payload: MatchEndPayload = {
      matchId: match.id,
      mode: match.mode,
      roomCode: match.roomCode,
      isRanked: match.isRanked,
      winnerId,
      loserId,
      reason,
      chain: match.chain,
      roundsPlayed: match.round,
      trophyDeltaByPlayer,
      newTrophiesByPlayer,
    };

    this.io.to(`match:${match.id}`).emit('match:ended', payload);

    if (this.onMatchEnded) {
      Promise.resolve(this.onMatchEnded(payload, match.players)).catch((err) => {
        console.error('[GameManager] onMatchEnded hook error:', err);
      });
    }

    // Clear activeMatchId on friend room so rematch can start cleanly
    if (match.roomCode) {
      const room = this.friendRooms.get(match.roomCode);
      if (room && room.activeMatchId === match.id) {
        room.activeMatchId = null;
        room.rematchVotes.clear();
      }
    }

    for (const p of match.players) {
      if (p.socketId) {
        this.socketToMatchId.delete(p.socketId);
        const s = this.io.sockets.sockets.get(p.socketId);
        s?.leave(`match:${match.id}`);
      }
    }
    this.matches.delete(match.id);
  }

  dispose(): void {
    for (const q of this.queue) clearTimeout(q.botTimer);
    this.queue.length = 0;
    for (const m of this.matches.values()) {
      if (m.turnTimer) clearTimeout(m.turnTimer);
      if (m.botTimer) clearTimeout(m.botTimer);
      for (const dt of m.disconnectTimers.values()) clearTimeout(dt);
    }
    this.matches.clear();
    this.friendRooms.clear();
  }
}
