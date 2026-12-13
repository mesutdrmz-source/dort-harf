export type JokerId =
  | 'pass'
  | 'extra_time'
  | 'double_letter'
  | 'hint'
  | 'pressure';

export const ALL_JOKERS: readonly JokerId[] = [
  'pass',
  'extra_time',
  'double_letter',
  'hint',
  'pressure',
] as const;

export type MatchMode = 'quick' | 'friend';

export interface PlayerSummary {
  id: string;
  username: string;
  trophies: number;
  rankName: string;
  isBot: boolean;
}

export interface ChainEntry {
  word: string;
  byPlayerId: string | null; // null for the initial starter word
  byUsername: string | null;
  wasDoubleLetter?: boolean;
}

export interface PlayerMatchState {
  id: string;
  socketId: string | null; // null if bot or temporarily disconnected
  username: string;
  trophies: number;
  rankName: string;
  isBot: boolean;
  loadout: JokerId[]; // max 3 jokers chosen before match
  usedJokers: JokerId[]; // max 1 use each per match
  doubleLetterActive: boolean;
}

export interface MatchPublicSnapshot {
  matchId: string;
  mode: MatchMode;
  roomCode: string | null;
  isRanked: boolean;
  round: number;
  turnDurationSeconds: number;
  remainingSeconds: number;
  turnEndsAtMs: number;
  activePlayerId: string;
  currentWord: string;
  chain: ChainEntry[];
  lastMoveWasPass: boolean;
  pressureOnNextTurn: boolean;
  players: [
    {
      id: string;
      username: string;
      trophies: number;
      rankName: string;
      isBot: boolean;
      loadout: JokerId[];
      usedJokers: JokerId[];
      doubleLetterActive: boolean;
    },
    {
      id: string;
      username: string;
      trophies: number;
      rankName: string;
      isBot: boolean;
      loadout: JokerId[];
      usedJokers: JokerId[];
      doubleLetterActive: boolean;
    },
  ];
}

export type MatchEndReason = 'timeout' | 'disconnect' | 'forfeit';

export interface MatchEndPayload {
  matchId: string;
  mode: MatchMode;
  roomCode: string | null;
  isRanked: boolean;
  winnerId: string;
  loserId: string;
  reason: MatchEndReason;
  chain: ChainEntry[];
  roundsPlayed: number;
  trophyDeltaByPlayer: Record<string, number>;
  newTrophiesByPlayer: Record<string, number>;
}
