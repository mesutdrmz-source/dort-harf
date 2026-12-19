import { ServerDictionary } from './dictionary';
import { JokerId, PlayerMatchState } from './types';

const BOT_NAMES = [
  'ZeynepK',
  'Kerem_34',
  'DefneNaz',
  'MertHan',
  'SelinA',
  'BurakT',
  'ElifSu',
  'ArdaB',
  'CemreY',
  'Kaan06',
  'İremS',
  'Oğuzhan',
  'EgeCan',
  'Yasemin',
  'Emre_35',
  'DuruM',
  'TunaK',
  'MelisA',
];

export function rankNameFromTrophies(trophies: number): string {
  if (trophies >= 3500) return 'Efsane Lügat';
  if (trophies >= 2900) return 'Söz Sultanı';
  if (trophies >= 2400) return 'Bilge Hatip';
  if (trophies >= 2000) return 'Söz Üstadı';
  if (trophies >= 1650) return 'Lügat Bekçisi';
  if (trophies >= 1350) return 'Söz Mimarı';
  if (trophies >= 1100) return 'Kelam Ustası';
  if (trophies >= 880) return 'Kalem Erbabı';
  if (trophies >= 680) return 'Dilbaz';
  if (trophies >= 500) return 'Zincir Örücü';
  if (trophies >= 360) return 'Sözcük Kurdu';
  if (trophies >= 240) return 'Kelime Kaşifi';
  if (trophies >= 140) return 'Harf Avcısı';
  if (trophies >= 60) return 'Hece Çırağı';
  return 'Acemi';
}

export function createSmartBot(humanTrophies: number): PlayerMatchState {
  const name = BOT_NAMES[Math.floor(Math.random() * BOT_NAMES.length)];
  const jitter = Math.floor(Math.random() * 90) - 45;
  const botTrophies = Math.max(0, humanTrophies + jitter);
  const id = `bot_${Date.now()}_${Math.floor(Math.random() * 10000)}`;

  // Bot brings a balanced 3-joker loadout
  const botLoadout: JokerId[] = ['pass', 'extra_time', 'double_letter'];

  return {
    id,
    socketId: null,
    username: name,
    trophies: botTrophies,
    rankName: rankNameFromTrophies(botTrophies),
    isBot: true,
    loadout: botLoadout,
    usedJokers: [],
    doubleLetterActive: false,
  };
}

export interface BotDecision {
  delayMs: number;
  action:
    | { type: 'word'; word: string; useDoubleLetter: boolean }
    | { type: 'pass' }
    | { type: 'timeout' };
}

/**
 * Computes a realistic, human-like move and thinking delay for the smart bot.
 */
export function decideBotMove(params: {
  dictionary: ServerDictionary;
  currentWord: string;
  usedWords: Set<string>;
  round: number;
  turnDurationSeconds: number;
  lastMoveWasPass: boolean;
  botState: PlayerMatchState;
  fastMode?: boolean;
}): BotDecision {
  const {
    dictionary,
    currentWord,
    usedWords,
    round,
    turnDurationSeconds,
    lastMoveWasPass,
    botState,
    fastMode = false,
  } = params;

  const oneStep = dictionary.unusedOneLetterNeighbors(currentWord, usedWords);

  // Realistic human thinking time (2.4s to 7.2s, safely inside turn limit)
  const maxSafeMs = Math.max(1500, (turnDurationSeconds - 2.2) * 1000);
  const rawDelayMs = fastMode
    ? 120
    : Math.min(maxSafeMs, 2200 + Math.floor(Math.random() * 4800));

  // After longer rallies (round >= 9), give the bot a natural chance to run out of time
  // so human players feel rewarded for long chains!
  if (!fastMode && round >= 9) {
    const stumbleChance = Math.min(0.28, (round - 8) * 0.04);
    if (Math.random() < stumbleChance) {
      return { delayMs: turnDurationSeconds * 1000 + 500, action: { type: 'timeout' } };
    }
  }

  if (oneStep.length > 0) {
    // Prefer words that aren't immediate dead ends early on, more varied later
    const sorted = [...oneStep].sort((a, b) => {
      const da = dictionary.unusedOneLetterNeighbors(a, usedWords).length;
      const db = dictionary.unusedOneLetterNeighbors(b, usedWords).length;
      return db - da;
    });
    const topPoolSize = Math.min(sorted.length, round < 6 ? 5 : sorted.length);
    const chosen = sorted[Math.floor(Math.random() * topPoolSize)];
    return {
      delayMs: rawDelayMs,
      action: { type: 'word', word: chosen, useDoubleLetter: false },
    };
  }

  // No 1-letter neighbor left (dead end!): bot checks its remaining jokers
  const canPass =
    !lastMoveWasPass &&
    botState.loadout.includes('pass') &&
    !botState.usedJokers.includes('pass');
  if (canPass) {
    return { delayMs: rawDelayMs, action: { type: 'pass' } };
  }

  const canDouble =
    botState.loadout.includes('double_letter') &&
    !botState.usedJokers.includes('double_letter');
  if (canDouble) {
    const twoStep = dictionary.unusedTwoLetterNeighbors(currentWord, usedWords);
    if (twoStep.length > 0) {
      const chosen = twoStep[Math.floor(Math.random() * twoStep.length)];
      return {
        delayMs: rawDelayMs,
        action: { type: 'word', word: chosen, useDoubleLetter: true },
      };
    }
  }

  // Truly trapped with no escape joker -> lets timer naturally expire (dead-end rule!)
  return {
    delayMs: turnDurationSeconds * 1000 + 500,
    action: { type: 'timeout' },
  };
}
