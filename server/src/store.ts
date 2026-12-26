import fs from 'fs';
import path from 'path';
import { createClient, SupabaseClient } from '@supabase/supabase-js';
import { rankNameFromTrophies } from './bot';
import { ALL_JOKERS, JokerId, MatchEndPayload, PlayerMatchState } from './types';

export type LeaderboardKind = 'global' | 'weekly' | 'daily';

export interface ProfileRecord {
  id: string;
  username: string;
  avatarId: string;
  akce: number;
  trophies: number;
  onlineWins: number;
  onlineMatches: number;
  bestFreeChain: number;
  totalWordsProduced: number;
  jokers: Record<JokerId, number>;
  updatedAt: string;
}

export interface ProfileSyncInput {
  userId: string;
  username?: string;
  avatarId?: string;
  akce?: number;
  trophies?: number;
  onlineWins?: number;
  onlineMatches?: number;
  bestFreeChain?: number;
  totalWordsProduced?: number;
  jokers?: Partial<Record<JokerId, number>>;
  dailyDateKey?: string;
  dailyBestChain?: number;
  weekKey?: string;
  weeklyTrophies?: number;
  weeklyWins?: number;
  weeklyMatches?: number;
}

export interface TrainingScoreInput {
  userId: string;
  username: string;
  avatarId?: string;
  mode: 'free' | 'daily';
  dateKey: string;
  chainLength: number;
  totalWords: number;
}

export interface LeaderboardEntry {
  rank: number;
  userId: string;
  username: string;
  avatarId: string;
  rankName: string;
  score: number;
  trophies: number;
  wins: number;
  matches: number;
}

export interface LeaderboardResponse {
  kind: LeaderboardKind;
  periodKey: string;
  entries: LeaderboardEntry[];
  myEntry: LeaderboardEntry | null;
  source: 'supabase' | 'local';
}

export interface RewardClaimResult {
  alreadyProcessed: boolean;
  transactionId: string;
  provider: 'admob_ssv' | 'revenuecat' | 'dev_reward';
  granted: Partial<Record<JokerId, number>>;
  akceGranted: number;
  akceBalance: number;
  inventory: Record<JokerId, number>;
}

export interface BuyJokerResult {
  ok: boolean;
  error?: string;
  jokerId: JokerId;
  quantity: number;
  cost: number;
  akceBalance: number;
  inventory: Record<JokerId, number>;
}

interface WeeklyRecord {
  weekKey: string;
  userId: string;
  username: string;
  avatarId: string;
  trophiesGained: number;
  wins: number;
  matches: number;
  updatedAt: string;
}

interface DailyRecord {
  dateKey: string;
  userId: string;
  username: string;
  avatarId: string;
  bestChain: number;
  updatedAt: string;
}

interface PersistedLocalData {
  profiles: Record<string, ProfileRecord>;
  weeklyScores: Record<string, WeeklyRecord>;
  dailyScores: Record<string, DailyRecord>;
  rewardTransactions: Record<
    string,
    {
      provider: 'admob_ssv' | 'revenuecat' | 'dev_reward';
      userId: string;
      granted: Partial<Record<JokerId, number>>;
      akceGranted?: number;
      createdAt: string;
    }
  >;
}

export interface DataStoreOptions {
  supabaseUrl?: string;
  supabaseServiceRoleKey?: string;
  persistPath?: string | null;
  seedDemoData?: boolean;
}

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function isUuid(value: string): boolean {
  return UUID_REGEX.test(value);
}

export function defaultJokers(): Record<JokerId, number> {
  return {
    pass: 3,
    extra_time: 3,
    double_letter: 3,
    hint: 3,
    pressure: 3,
  };
}

export function todayDateKey(date = new Date()): string {
  const y = date.getFullYear().toString().padStart(4, '0');
  const m = (date.getMonth() + 1).toString().padStart(2, '0');
  const d = date.getDate().toString().padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export function currentWeekKey(date = new Date()): string {
  const utc = new Date(
    Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()),
  );
  const dayNum = utc.getUTCDay() || 7;
  utc.setUTCDate(utc.getUTCDate() + 4 - dayNum);
  const yearStart = new Date(Date.UTC(utc.getUTCFullYear(), 0, 1));
  const weekNo = Math.ceil(
    ((utc.getTime() - yearStart.getTime()) / 86400000 + 1) / 7,
  );
  return `${utc.getUTCFullYear()}-W${weekNo.toString().padStart(2, '0')}`;
}

function sanitizeUsername(name?: string): string {
  const cleaned = (name ?? '').trim();
  if (!cleaned) return 'Misafir';
  return cleaned.slice(0, 20);
}

function sanitizeAvatar(avatarId?: string): string {
  const allowed = new Set([
    'quill',
    'tile',
    'oak',
    'compass',
    'trophy',
    'book',
    'owl',
    'crown',
    'hourglass',
    'lantern',
    'key',
    'scroll',
  ]);
  if (avatarId && allowed.has(avatarId)) return avatarId;
  return 'quill';
}

export class DataStore {
  private readonly supabase: SupabaseClient | null;
  private readonly persistPath: string | null;
  private data: PersistedLocalData;
  public lastSupabaseError: string | null = null;

  constructor(options: DataStoreOptions = {}) {
    const url = (options.supabaseUrl ?? process.env.SUPABASE_URL ?? '').trim();
    const key = (
      options.supabaseServiceRoleKey ??
      process.env.SUPABASE_SERVICE_ROLE_KEY ??
      ''
    ).trim();

    this.supabase = url && key ? createClient(url, key) : null;

    if (options.persistPath === null) {
      this.persistPath = null;
    } else {
      this.persistPath =
        options.persistPath ??
        path.resolve(__dirname, '..', 'data', 'local_store.json');
    }

    this.data = this.loadLocalData();

    const shouldSeed =
      options.seedDemoData ?? (this.supabase === null && this.persistPath !== null);
    if (shouldSeed && Object.keys(this.data.profiles).length === 0) {
      this.seedDemoLeaderboardData();
      this.saveLocalData();
    }
  }

  get isSupabaseConfigured(): boolean {
    return this.supabase !== null;
  }

  private loadLocalData(): PersistedLocalData {
    if (this.persistPath && fs.existsSync(this.persistPath)) {
      try {
        const raw = fs.readFileSync(this.persistPath, 'utf-8');
        const parsed = JSON.parse(raw) as Partial<PersistedLocalData>;
        return {
          profiles: parsed.profiles ?? {},
          weeklyScores: parsed.weeklyScores ?? {},
          dailyScores: parsed.dailyScores ?? {},
          rewardTransactions: parsed.rewardTransactions ?? {},
        };
      } catch {
        // Ignore corrupt local file and rebuild cleanly
      }
    }
    return {
      profiles: {},
      weeklyScores: {},
      dailyScores: {},
      rewardTransactions: {},
    };
  }

  private saveLocalData(): void {
    if (!this.persistPath) return;
    try {
      const dir = path.dirname(this.persistPath);
      if (!fs.existsSync(dir)) {
        fs.mkdirSync(dir, { recursive: true });
      }
      fs.writeFileSync(
        this.persistPath,
        JSON.stringify(this.data, null, 2),
        'utf-8',
      );
    } catch {
      // Non-fatal in dev mode
    }
  }

  private seedDemoLeaderboardData(): void {
    const today = todayDateKey();
    const week = currentWeekKey();
    const nowIso = new Date().toISOString();

    const seeds: Array<{
      id: string;
      username: string;
      avatarId: string;
      trophies: number;
      wins: number;
      matches: number;
      bestChain: number;
      weeklyTrophies: number;
      weeklyWins: number;
      dailyChain: number;
    }> = [
      {
        id: 'seed_elif',
        username: 'ElifSu',
        avatarId: 'trophy',
        trophies: 1480,
        wins: 84,
        matches: 102,
        bestChain: 34,
        weeklyTrophies: 320,
        weeklyWins: 18,
        dailyChain: 21,
      },
      {
        id: 'seed_kerem',
        username: 'Kerem_34',
        avatarId: 'quill',
        trophies: 1120,
        wins: 63,
        matches: 85,
        bestChain: 28,
        weeklyTrophies: 260,
        weeklyWins: 14,
        dailyChain: 18,
      },
      {
        id: 'seed_zeynep',
        username: 'ZeynepK',
        avatarId: 'book',
        trophies: 940,
        wins: 52,
        matches: 71,
        bestChain: 26,
        weeklyTrophies: 210,
        weeklyWins: 12,
        dailyChain: 16,
      },
      {
        id: 'seed_mert',
        username: 'MertHan',
        avatarId: 'compass',
        trophies: 690,
        wins: 39,
        matches: 58,
        bestChain: 22,
        weeklyTrophies: 180,
        weeklyWins: 10,
        dailyChain: 14,
      },
      {
        id: 'seed_defne',
        username: 'DefneNaz',
        avatarId: 'oak',
        trophies: 540,
        wins: 31,
        matches: 44,
        bestChain: 19,
        weeklyTrophies: 140,
        weeklyWins: 8,
        dailyChain: 13,
      },
      {
        id: 'seed_arda',
        username: 'ArdaB',
        avatarId: 'tile',
        trophies: 380,
        wins: 22,
        matches: 36,
        bestChain: 17,
        weeklyTrophies: 110,
        weeklyWins: 6,
        dailyChain: 11,
      },
      {
        id: 'seed_selin',
        username: 'SelinA',
        avatarId: 'quill',
        trophies: 260,
        wins: 15,
        matches: 24,
        bestChain: 15,
        weeklyTrophies: 80,
        weeklyWins: 5,
        dailyChain: 9,
      },
      {
        id: 'seed_kaan',
        username: 'Kaan06',
        avatarId: 'compass',
        trophies: 140,
        wins: 9,
        matches: 16,
        bestChain: 12,
        weeklyTrophies: 60,
        weeklyWins: 3,
        dailyChain: 7,
      },
    ];

    for (const s of seeds) {
      this.data.profiles[s.id] = {
        id: s.id,
        username: s.username,
        avatarId: s.avatarId,
        akce: 100,
        trophies: s.trophies,
        onlineWins: s.wins,
        onlineMatches: s.matches,
        bestFreeChain: s.bestChain,
        totalWordsProduced: s.matches * 9,
        jokers: defaultJokers(),
        updatedAt: nowIso,
      };
      this.data.weeklyScores[`${week}:${s.id}`] = {
        weekKey: week,
        userId: s.id,
        username: s.username,
        avatarId: s.avatarId,
        trophiesGained: s.weeklyTrophies,
        wins: s.weeklyWins,
        matches: s.weeklyWins + 4,
        updatedAt: nowIso,
      };
      this.data.dailyScores[`${today}:${s.id}`] = {
        dateKey: today,
        userId: s.id,
        username: s.username,
        avatarId: s.avatarId,
        bestChain: s.dailyChain,
        updatedAt: nowIso,
      };
    }
  }

  private ensureLocalProfile(userId: string, username?: string, avatarId?: string): ProfileRecord {
    const existing = this.data.profiles[userId];
    if (existing) {
      if (typeof existing.akce !== 'number') {
        existing.akce = 100;
      }
      if (username && username.trim()) {
        existing.username = sanitizeUsername(username);
      }
      if (avatarId) {
        existing.avatarId = sanitizeAvatar(avatarId);
      }
      return existing;
    }

    const created: ProfileRecord = {
      id: userId,
      username: sanitizeUsername(username),
      avatarId: sanitizeAvatar(avatarId),
      akce: 100,
      trophies: 0,
      onlineWins: 0,
      onlineMatches: 0,
      bestFreeChain: 0,
      totalWordsProduced: 0,
      jokers: defaultJokers(),
      updatedAt: new Date().toISOString(),
    };
    this.data.profiles[userId] = created;
    return created;
  }

  private recordSupabaseError(context: string, error: { message: string } | null): boolean {
    if (!error) return false;
    this.lastSupabaseError = `${context}: ${error.message}`;
    console.error(`[DataStore] Supabase ${context} error:`, error.message);
    return true;
  }

  async syncProfile(input: ProfileSyncInput): Promise<ProfileRecord> {
    const cleanId = input.userId.trim();
    const hadLocalProfile = Boolean(this.data.profiles[cleanId]);
    const profile = this.ensureLocalProfile(
      cleanId,
      input.username,
      input.avatarId,
    );

    // If Render just woke up with empty RAM, hydrate existing cloud stats first so we never regress
    let existedInCloud = false;
    if (this.supabase && !hadLocalProfile) {
      try {
        const { data: cloudRow, error } = await this.supabase
          .from('profiles')
          .select(
            'id, username, avatar_id, akce, trophies, online_wins, online_matches, best_free_chain, total_words_produced',
          )
          .eq('id', cleanId)
          .maybeSingle();

        if (!this.recordSupabaseError('syncProfile.fetch', error) && cloudRow) {
          existedInCloud = true;
          profile.akce = Math.max(profile.akce, cloudRow.akce ?? 100);
          profile.trophies = Math.max(profile.trophies, cloudRow.trophies ?? 0);
          profile.onlineWins = Math.max(
            profile.onlineWins,
            cloudRow.online_wins ?? 0,
          );
          profile.onlineMatches = Math.max(
            profile.onlineMatches,
            cloudRow.online_matches ?? 0,
          );
          profile.bestFreeChain = Math.max(
            profile.bestFreeChain,
            cloudRow.best_free_chain ?? 0,
          );
          profile.totalWordsProduced = Math.max(
            profile.totalWordsProduced,
            cloudRow.total_words_produced ?? 0,
          );
        }
      } catch (err) {
        console.error('[DataStore] Supabase syncProfile.fetch error:', err);
      }
    }

    // Merge high-water marks safely so switching devices never regresses progress
    if (!existedInCloud && !hadLocalProfile && typeof input.akce === 'number' && input.akce >= 0) {
      profile.akce = Math.floor(input.akce);
    }
    if (typeof input.trophies === 'number' && input.trophies >= 0) {
      profile.trophies = Math.max(profile.trophies, Math.floor(input.trophies));
    }
    if (typeof input.onlineWins === 'number' && input.onlineWins >= 0) {
      profile.onlineWins = Math.max(profile.onlineWins, Math.floor(input.onlineWins));
    }
    if (typeof input.onlineMatches === 'number' && input.onlineMatches >= 0) {
      profile.onlineMatches = Math.max(
        profile.onlineMatches,
        Math.floor(input.onlineMatches),
      );
    }
    if (typeof input.bestFreeChain === 'number' && input.bestFreeChain >= 0) {
      profile.bestFreeChain = Math.max(
        profile.bestFreeChain,
        Math.floor(input.bestFreeChain),
      );
    }
    if (
      typeof input.totalWordsProduced === 'number' &&
      input.totalWordsProduced >= 0
    ) {
      profile.totalWordsProduced = Math.max(
        profile.totalWordsProduced,
        Math.floor(input.totalWordsProduced),
      );
    }

    // Keep local joker counts synced on initial upload if server hasn't customized them yet
    if (input.jokers) {
      for (const j of ALL_JOKERS) {
        const incoming = input.jokers[j];
        if (typeof incoming === 'number' && incoming >= 0) {
          profile.jokers[j] = Math.max(profile.jokers[j] ?? 3, Math.floor(incoming));
        }
      }
    }

    const nowIso = new Date().toISOString();
    profile.updatedAt = nowIso;

    // Sync today's Daily Word best chain if provided
    const dailyKey = (input.dailyDateKey ?? '').trim() || todayDateKey();
    const incomingDaily =
      typeof input.dailyBestChain === 'number' && input.dailyBestChain > 0
        ? Math.floor(input.dailyBestChain)
        : 0;
    let syncedDailyBest = 0;
    if (incomingDaily > 0) {
      const localDailyKey = `${dailyKey}:${cleanId}`;
      const prevDaily = this.data.dailyScores[localDailyKey];
      syncedDailyBest = Math.max(prevDaily?.bestChain ?? 0, incomingDaily);
      this.data.dailyScores[localDailyKey] = {
        dateKey: dailyKey,
        userId: cleanId,
        username: profile.username,
        avatarId: profile.avatarId,
        bestChain: syncedDailyBest,
        updatedAt: nowIso,
      };
    }

    // Sync current week's stats if provided, or seed first-time cloud migration once
    const weekKey = (input.weekKey ?? '').trim() || currentWeekKey();
    const wkMapKey = `${weekKey}:${cleanId}`;
    const incomingWkTrophies =
      typeof input.weeklyTrophies === 'number' && input.weeklyTrophies >= 0
        ? Math.floor(input.weeklyTrophies)
        : -1;
    const incomingWkWins =
      typeof input.weeklyWins === 'number' && input.weeklyWins >= 0
        ? Math.floor(input.weeklyWins)
        : -1;
    const incomingWkMatches =
      typeof input.weeklyMatches === 'number' && input.weeklyMatches >= 0
        ? Math.floor(input.weeklyMatches)
        : -1;

    let weeklyToPersist: WeeklyRecord | null = null;
    if (incomingWkTrophies > 0 || incomingWkWins > 0 || incomingWkMatches > 0) {
      const prevWk = this.data.weeklyScores[wkMapKey];
      weeklyToPersist = {
        weekKey,
        userId: cleanId,
        username: profile.username,
        avatarId: profile.avatarId,
        trophiesGained: Math.max(prevWk?.trophiesGained ?? 0, Math.max(0, incomingWkTrophies)),
        wins: Math.max(prevWk?.wins ?? 0, Math.max(0, incomingWkWins)),
        matches: Math.max(prevWk?.matches ?? 0, Math.max(0, incomingWkMatches)),
        updatedAt: nowIso,
      };
      this.data.weeklyScores[wkMapKey] = weeklyToPersist;
    } else if (!existedInCloud && (profile.trophies > 0 || profile.onlineMatches > 0)) {
      // One-time initial migration for players already active this week before cloud persistence
      const prevWk = this.data.weeklyScores[wkMapKey];
      weeklyToPersist = {
        weekKey,
        userId: cleanId,
        username: profile.username,
        avatarId: profile.avatarId,
        trophiesGained: Math.max(prevWk?.trophiesGained ?? 0, profile.trophies),
        wins: Math.max(prevWk?.wins ?? 0, profile.onlineWins),
        matches: Math.max(prevWk?.matches ?? 0, profile.onlineMatches),
        updatedAt: nowIso,
      };
      this.data.weeklyScores[wkMapKey] = weeklyToPersist;
    }

    // Update weekly & daily username/avatar cache
    for (const wk of Object.values(this.data.weeklyScores)) {
      if (wk.userId === cleanId) {
        wk.username = profile.username;
        wk.avatarId = profile.avatarId;
      }
    }
    for (const dl of Object.values(this.data.dailyScores)) {
      if (dl.userId === cleanId) {
        dl.username = profile.username;
        dl.avatarId = profile.avatarId;
      }
    }

    this.saveLocalData();

    if (this.supabase) {
      try {
        const { error: profileErr } = await this.supabase.from('profiles').upsert({
          id: cleanId,
          username: profile.username,
          avatar_id: profile.avatarId,
          akce: profile.akce,
          trophies: profile.trophies,
          online_wins: profile.onlineWins,
          online_matches: profile.onlineMatches,
          best_free_chain: profile.bestFreeChain,
          total_words_produced: profile.totalWordsProduced,
          updated_at: profile.updatedAt,
        });

        if (!this.recordSupabaseError('syncProfile.profiles', profileErr)) {
          this.lastSupabaseError = null;

          const jokerRows = ALL_JOKERS.map((j) => ({
            user_id: cleanId,
            joker_id: j,
            quantity: profile.jokers[j],
            updated_at: profile.updatedAt,
          }));
          const { error: jokerErr } = await this.supabase
            .from('joker_inventory')
            .upsert(jokerRows, { onConflict: 'user_id,joker_id' });
          this.recordSupabaseError('syncProfile.jokers', jokerErr);

          if (syncedDailyBest > 0) {
            const { data: existingDaily } = await this.supabase
              .from('daily_scores')
              .select('best_chain')
              .eq('date_key', dailyKey)
              .eq('user_id', cleanId)
              .maybeSingle();
            const bestChain = Math.max(
              existingDaily?.best_chain ?? 0,
              syncedDailyBest,
            );
            const { error: dailyErr } = await this.supabase
              .from('daily_scores')
              .upsert(
                {
                  date_key: dailyKey,
                  user_id: cleanId,
                  username: profile.username,
                  avatar_id: profile.avatarId,
                  best_chain: bestChain,
                  updated_at: nowIso,
                },
                { onConflict: 'date_key,user_id' },
              );
            this.recordSupabaseError('syncProfile.daily_scores', dailyErr);
          }

          if (weeklyToPersist) {
            const { data: existingWk } = await this.supabase
              .from('weekly_scores')
              .select('trophies_gained, wins, matches')
              .eq('week_key', weekKey)
              .eq('user_id', cleanId)
              .maybeSingle();
            const mergedTrophies = Math.max(
              existingWk?.trophies_gained ?? 0,
              weeklyToPersist.trophiesGained,
            );
            const mergedWins = Math.max(
              existingWk?.wins ?? 0,
              weeklyToPersist.wins,
            );
            const mergedMatches = Math.max(
              existingWk?.matches ?? 0,
              weeklyToPersist.matches,
            );
            weeklyToPersist.trophiesGained = mergedTrophies;
            weeklyToPersist.wins = mergedWins;
            weeklyToPersist.matches = mergedMatches;

            const { error: wkErr } = await this.supabase
              .from('weekly_scores')
              .upsert(
                {
                  week_key: weekKey,
                  user_id: cleanId,
                  username: profile.username,
                  avatar_id: profile.avatarId,
                  trophies_gained: mergedTrophies,
                  wins: mergedWins,
                  matches: mergedMatches,
                  updated_at: nowIso,
                },
                { onConflict: 'week_key,user_id' },
              );
            this.recordSupabaseError('syncProfile.weekly_scores', wkErr);
          }
        }
      } catch (err) {
        this.lastSupabaseError = `syncProfile: ${String(err)}`;
        console.error('[DataStore] Supabase syncProfile error:', err);
      }
    }

    return {
      ...profile,
      jokers: { ...profile.jokers },
    };
  }

  async recordOnlineMatchResult(
    payload: MatchEndPayload,
    players: [PlayerMatchState, PlayerMatchState],
  ): Promise<void> {
    const week = currentWeekKey();
    const nowIso = new Date().toISOString();

    for (const p of players) {
      if (p.isBot) continue;
      const profile = this.ensureLocalProfile(p.id, p.username);
      const delta = payload.trophyDeltaByPlayer[p.id] ?? 0;
      const won = payload.winnerId === p.id;

      if (payload.isRanked) {
        const nextTrophies = payload.newTrophiesByPlayer[p.id];
        profile.trophies =
          typeof nextTrophies === 'number'
            ? Math.max(0, nextTrophies)
            : Math.max(0, profile.trophies + delta);
        profile.onlineMatches += 1;
        if (won) profile.onlineWins += 1;

        const wkKey = `${week}:${p.id}`;
        let existingWk = this.data.weeklyScores[wkKey];
        if (!existingWk && this.supabase) {
          try {
            const { data: cloudWk } = await this.supabase
              .from('weekly_scores')
              .select('trophies_gained, wins, matches')
              .eq('week_key', week)
              .eq('user_id', p.id)
              .maybeSingle();
            if (cloudWk) {
              existingWk = {
                weekKey: week,
                userId: p.id,
                username: profile.username,
                avatarId: profile.avatarId,
                trophiesGained: cloudWk.trophies_gained ?? 0,
                wins: cloudWk.wins ?? 0,
                matches: cloudWk.matches ?? 0,
                updatedAt: nowIso,
              };
            }
          } catch (_) {
            // Fall back to fresh weekly record
          }
        }
        existingWk ??= {
          weekKey: week,
          userId: p.id,
          username: profile.username,
          avatarId: profile.avatarId,
          trophiesGained: 0,
          wins: 0,
          matches: 0,
          updatedAt: nowIso,
        };
        existingWk.username = profile.username;
        existingWk.avatarId = profile.avatarId;
        existingWk.trophiesGained = Math.max(0, existingWk.trophiesGained + delta);
        existingWk.matches += 1;
        if (won) existingWk.wins += 1;
        existingWk.updatedAt = nowIso;
        this.data.weeklyScores[wkKey] = existingWk;
      }

      const myWords = payload.chain.filter((e) => e.byPlayerId === p.id).length;
      profile.totalWordsProduced += myWords;
      profile.updatedAt = nowIso;

      if (this.supabase) {
        try {
          const { error: profErr } = await this.supabase.from('profiles').upsert({
            id: p.id,
            username: profile.username,
            avatar_id: profile.avatarId,
            akce: profile.akce,
            trophies: profile.trophies,
            online_wins: profile.onlineWins,
            online_matches: profile.onlineMatches,
            total_words_produced: profile.totalWordsProduced,
            updated_at: nowIso,
          });
          if (!this.recordSupabaseError('matchResult.profiles', profErr) && payload.isRanked) {
            const wk = this.data.weeklyScores[`${week}:${p.id}`];
            const { error: wkErr } = await this.supabase.from('weekly_scores').upsert(
              {
                week_key: week,
                user_id: p.id,
                username: profile.username,
                avatar_id: profile.avatarId,
                trophies_gained: wk.trophiesGained,
                wins: wk.wins,
                matches: wk.matches,
                updated_at: nowIso,
              },
              { onConflict: 'week_key,user_id' },
            );
            this.recordSupabaseError('matchResult.weekly_scores', wkErr);
          }
        } catch (err) {
          console.error('[DataStore] Supabase recordOnlineMatchResult error:', err);
        }
      }
    }

    if (this.supabase) {
      const [p1, p2] = players;
      try {
        const { error: histErr } = await this.supabase.from('match_history').insert({
          mode: payload.mode,
          is_ranked: payload.isRanked,
          player1_id: !p1.isBot ? p1.id : null,
          player2_id: !p2.isBot ? p2.id : null,
          vs_bot: p1.isBot || p2.isBot,
          winner_id: payload.winnerId && !players.find((pl) => pl.id === payload.winnerId)?.isBot
            ? payload.winnerId
            : null,
          end_reason: payload.reason,
          chain_words: payload.chain.map((c) => c.word),
          rounds_played: payload.roundsPlayed,
        });
        this.recordSupabaseError('matchResult.match_history', histErr);
      } catch (err) {
        console.error('[DataStore] Supabase match_history insert error:', err);
      }
    }

    this.saveLocalData();
  }

  async recordTrainingScore(input: TrainingScoreInput): Promise<ProfileRecord> {
    const profile = this.ensureLocalProfile(
      input.userId,
      input.username,
      input.avatarId,
    );
    const nowIso = new Date().toISOString();
    const chainLength = Math.max(0, Math.floor(input.chainLength));
    const totalWords = Math.max(0, Math.floor(input.totalWords));

    let dailyDateKeyToSave = '';
    let dailyBestToSave = 0;

    if (input.mode === 'free') {
      profile.bestFreeChain = Math.max(profile.bestFreeChain, chainLength);
    } else if (input.mode === 'daily') {
      const dateKey = input.dateKey || todayDateKey();
      const key = `${dateKey}:${input.userId}`;
      const prev = this.data.dailyScores[key];
      const best = Math.max(prev?.bestChain ?? 0, chainLength);
      this.data.dailyScores[key] = {
        dateKey,
        userId: input.userId,
        username: profile.username,
        avatarId: profile.avatarId,
        bestChain: best,
        updatedAt: nowIso,
      };
      dailyDateKeyToSave = dateKey;
      dailyBestToSave = best;
    }

    profile.totalWordsProduced = Math.max(profile.totalWordsProduced, totalWords);
    profile.updatedAt = nowIso;
    this.saveLocalData();

    // Always upsert parent profile row FIRST so daily_scores FK never fails
    if (this.supabase) {
      try {
        const { error: profErr } = await this.supabase.from('profiles').upsert({
          id: input.userId,
          username: profile.username,
          avatar_id: profile.avatarId,
          akce: profile.akce,
          trophies: profile.trophies,
          online_wins: profile.onlineWins,
          online_matches: profile.onlineMatches,
          best_free_chain: profile.bestFreeChain,
          total_words_produced: profile.totalWordsProduced,
          updated_at: nowIso,
        });
        if (
          !this.recordSupabaseError('training.profiles', profErr) &&
          dailyDateKeyToSave
        ) {
          const { data: existingDaily } = await this.supabase
            .from('daily_scores')
            .select('best_chain')
            .eq('date_key', dailyDateKeyToSave)
            .eq('user_id', input.userId)
            .maybeSingle();
          const finalBest = Math.max(
            existingDaily?.best_chain ?? 0,
            dailyBestToSave,
          );
          const { error: dailyErr } = await this.supabase
            .from('daily_scores')
            .upsert(
              {
                date_key: dailyDateKeyToSave,
                user_id: input.userId,
                username: profile.username,
                avatar_id: profile.avatarId,
                best_chain: finalBest,
                updated_at: nowIso,
              },
              { onConflict: 'date_key,user_id' },
            );
          this.recordSupabaseError('training.daily_scores', dailyErr);
        }
      } catch (err) {
        console.error('[DataStore] Supabase training profile error:', err);
      }
    }

    return { ...profile, jokers: { ...profile.jokers } };
  }

  async getLeaderboard(
    kind: LeaderboardKind,
    options: { dateKey?: string; userId?: string; limit?: number } = {},
  ): Promise<LeaderboardResponse> {
    const limit = Math.min(Math.max(options.limit ?? 50, 1), 100);
    const dateKey = options.dateKey || todayDateKey();
    const weekKey = currentWeekKey();

    if (this.supabase) {
      try {
        if (kind === 'global') {
          const { data, error } = await this.supabase
            .from('profiles')
            .select('id, username, avatar_id, trophies, online_wins, online_matches')
            .order('trophies', { ascending: false })
            .order('online_wins', { ascending: false })
            .limit(limit);

          if (error) {
            this.lastSupabaseError = error.message;
            console.error('[DataStore] Supabase global leaderboard error:', error.message);
          } else if (data) {
            this.lastSupabaseError = null;
            const byId = new Map<string, LeaderboardEntry>();
            for (const row of data) {
              byId.set(row.id, {
                rank: 0,
                userId: row.id,
                username: row.username ?? 'Misafir',
                avatarId: row.avatar_id ?? 'quill',
                rankName: rankNameFromTrophies(row.trophies ?? 0),
                score: row.trophies ?? 0,
                trophies: row.trophies ?? 0,
                wins: row.online_wins ?? 0,
                matches: row.online_matches ?? 0,
              });
            }
            // Also merge active non-UUID local players so everyone appears together
            for (const p of Object.values(this.data.profiles)) {
              if (!byId.has(p.id)) {
                byId.set(p.id, {
                  rank: 0,
                  userId: p.id,
                  username: p.username,
                  avatarId: p.avatarId,
                  rankName: rankNameFromTrophies(p.trophies),
                  score: p.trophies,
                  trophies: p.trophies,
                  wins: p.onlineWins,
                  matches: p.onlineMatches,
                });
              }
            }
            const entries = Array.from(byId.values())
              .sort((a, b) => b.trophies - a.trophies || b.wins - a.wins)
              .slice(0, limit)
              .map((e, idx) => ({ ...e, rank: idx + 1 }));
            const myEntry = options.userId
              ? entries.find((e) => e.userId === options.userId) ?? null
              : null;
            return {
              kind,
              periodKey: 'all',
              entries,
              myEntry,
              source: 'supabase',
            };
          }
        } else if (kind === 'weekly') {
          const { data, error } = await this.supabase
            .from('weekly_scores')
            .select('user_id, username, avatar_id, trophies_gained, wins, matches')
            .eq('week_key', weekKey)
            .order('trophies_gained', { ascending: false })
            .order('wins', { ascending: false })
            .limit(limit);

          if (error) {
            this.recordSupabaseError('leaderboard.weekly', error);
          } else if (data) {
            this.lastSupabaseError = null;
            const byId = new Map<string, LeaderboardEntry>();
            for (const row of data) {
              const localProf = this.data.profiles[row.user_id];
              byId.set(row.user_id, {
                rank: 0,
                userId: row.user_id,
                username: row.username ?? localProf?.username ?? 'Misafir',
                avatarId: row.avatar_id ?? localProf?.avatarId ?? 'quill',
                rankName: rankNameFromTrophies(
                  localProf?.trophies ?? row.trophies_gained ?? 0,
                ),
                score: row.trophies_gained ?? 0,
                trophies: localProf?.trophies ?? row.trophies_gained ?? 0,
                wins: row.wins ?? 0,
                matches: row.matches ?? 0,
              });
            }
            for (const w of Object.values(this.data.weeklyScores)) {
              if (w.weekKey !== weekKey) continue;
              const existing = byId.get(w.userId);
              if (!existing || w.trophiesGained > existing.score) {
                const localProf = this.data.profiles[w.userId];
                byId.set(w.userId, {
                  rank: 0,
                  userId: w.userId,
                  username: localProf?.username ?? w.username,
                  avatarId: localProf?.avatarId ?? w.avatarId,
                  rankName: rankNameFromTrophies(
                    localProf?.trophies ?? w.trophiesGained,
                  ),
                  score: w.trophiesGained,
                  trophies: localProf?.trophies ?? w.trophiesGained,
                  wins: Math.max(existing?.wins ?? 0, w.wins),
                  matches: Math.max(existing?.matches ?? 0, w.matches),
                });
              }
            }
            const entries = Array.from(byId.values())
              .sort((a, b) => b.score - a.score || b.wins - a.wins)
              .slice(0, limit)
              .map((e, idx) => ({ ...e, rank: idx + 1 }));
            const myEntry = options.userId
              ? entries.find((e) => e.userId === options.userId) ?? null
              : null;
            return {
              kind,
              periodKey: weekKey,
              entries,
              myEntry,
              source: 'supabase',
            };
          }
        } else if (kind === 'daily') {
          const { data, error } = await this.supabase
            .from('daily_scores')
            .select('user_id, username, avatar_id, best_chain')
            .eq('date_key', dateKey)
            .order('best_chain', { ascending: false })
            .limit(limit);

          if (error) {
            this.recordSupabaseError('leaderboard.daily', error);
          } else if (data) {
            this.lastSupabaseError = null;
            const byId = new Map<string, LeaderboardEntry>();
            for (const row of data) {
              const localProf = this.data.profiles[row.user_id];
              byId.set(row.user_id, {
                rank: 0,
                userId: row.user_id,
                username: row.username ?? localProf?.username ?? 'Misafir',
                avatarId: row.avatar_id ?? localProf?.avatarId ?? 'quill',
                rankName: 'Günün Kelimesi',
                score: row.best_chain ?? 0,
                trophies: localProf?.trophies ?? 0,
                wins: localProf?.onlineWins ?? 0,
                matches: localProf?.onlineMatches ?? 0,
              });
            }
            for (const d of Object.values(this.data.dailyScores)) {
              if (d.dateKey !== dateKey) continue;
              const existing = byId.get(d.userId);
              if (!existing || d.bestChain > existing.score) {
                const localProf = this.data.profiles[d.userId];
                byId.set(d.userId, {
                  rank: 0,
                  userId: d.userId,
                  username: localProf?.username ?? d.username,
                  avatarId: localProf?.avatarId ?? d.avatarId,
                  rankName: 'Günün Kelimesi',
                  score: d.bestChain,
                  trophies: localProf?.trophies ?? 0,
                  wins: localProf?.onlineWins ?? 0,
                  matches: localProf?.onlineMatches ?? 0,
                });
              }
            }
            const entries = Array.from(byId.values())
              .sort((a, b) => b.score - a.score)
              .slice(0, limit)
              .map((e, idx) => ({ ...e, rank: idx + 1 }));
            const myEntry = options.userId
              ? entries.find((e) => e.userId === options.userId) ?? null
              : null;
            return {
              kind,
              periodKey: dateKey,
              entries,
              myEntry,
              source: 'supabase',
            };
          }
        }
      } catch (err) {
        console.error('[DataStore] Supabase getLeaderboard error:', err);
      }
    }

    // Local store fallback
    if (kind === 'global') {
      const sorted = Object.values(this.data.profiles).sort(
        (a, b) => b.trophies - a.trophies || b.onlineWins - a.onlineWins,
      );
      const allEntries: LeaderboardEntry[] = sorted.map((p, idx) => ({
        rank: idx + 1,
        userId: p.id,
        username: p.username,
        avatarId: p.avatarId,
        rankName: rankNameFromTrophies(p.trophies),
        score: p.trophies,
        trophies: p.trophies,
        wins: p.onlineWins,
        matches: p.onlineMatches,
      }));
      const myEntry = options.userId
        ? allEntries.find((e) => e.userId === options.userId) ?? null
        : null;
      return {
        kind,
        periodKey: 'all',
        entries: allEntries.slice(0, limit),
        myEntry,
        source: 'local',
      };
    }

    if (kind === 'weekly') {
      const sorted = Object.values(this.data.weeklyScores)
        .filter((w) => w.weekKey === weekKey)
        .sort((a, b) => b.trophiesGained - a.trophiesGained || b.wins - a.wins);
      const allEntries: LeaderboardEntry[] = sorted.map((w, idx) => {
        const profile = this.data.profiles[w.userId];
        return {
          rank: idx + 1,
          userId: w.userId,
          username: profile?.username ?? w.username,
          avatarId: profile?.avatarId ?? w.avatarId,
          rankName: rankNameFromTrophies(profile?.trophies ?? w.trophiesGained),
          score: w.trophiesGained,
          trophies: profile?.trophies ?? w.trophiesGained,
          wins: w.wins,
          matches: w.matches,
        };
      });
      const myEntry = options.userId
        ? allEntries.find((e) => e.userId === options.userId) ?? null
        : null;
      return {
        kind,
        periodKey: weekKey,
        entries: allEntries.slice(0, limit),
        myEntry,
        source: 'local',
      };
    }

    // daily
    const sorted = Object.values(this.data.dailyScores)
      .filter((d) => d.dateKey === dateKey)
      .sort((a, b) => b.bestChain - a.bestChain);
    const allEntries: LeaderboardEntry[] = sorted.map((d, idx) => {
      const profile = this.data.profiles[d.userId];
      return {
        rank: idx + 1,
        userId: d.userId,
        username: profile?.username ?? d.username,
        avatarId: profile?.avatarId ?? d.avatarId,
        rankName: rankNameFromTrophies(profile?.trophies ?? 0),
        score: d.bestChain,
        trophies: profile?.trophies ?? 0,
        wins: profile?.onlineWins ?? 0,
        matches: profile?.onlineMatches ?? 0,
      };
    });
    const myEntry = options.userId
      ? allEntries.find((e) => e.userId === options.userId) ?? null
      : null;
    return {
      kind: 'daily',
      periodKey: dateKey,
      entries: allEntries.slice(0, limit),
      myEntry,
      source: 'local',
    };
  }

  async claimRewardTransaction(params: {
    transactionId: string;
    provider: 'admob_ssv' | 'revenuecat' | 'dev_reward';
    userId: string;
    deltas?: Partial<Record<JokerId, number>>;
    akceDelta?: number;
  }): Promise<RewardClaimResult> {
    const txId = params.transactionId.trim();
    const profile = this.ensureLocalProfile(params.userId);

    // Check idempotency in local cache first
    const existingLocal = this.data.rewardTransactions[txId];
    if (existingLocal) {
      return {
        alreadyProcessed: true,
        transactionId: txId,
        provider: existingLocal.provider,
        granted: { ...existingLocal.granted },
        akceGranted: existingLocal.akceGranted ?? 0,
        akceBalance: profile.akce,
        inventory: { ...profile.jokers },
      };
    }

    // Check idempotency in Supabase if configured
    if (this.supabase) {
      try {
        const { data: existingRow } = await this.supabase
          .from('reward_transactions')
          .select('transaction_id, provider, reward_payload')
          .eq('transaction_id', txId)
          .maybeSingle();

        if (existingRow) {
          const payload =
            (existingRow.reward_payload as Record<string, unknown>) ?? {};
          return {
            alreadyProcessed: true,
            transactionId: txId,
            provider: existingRow.provider,
            granted: (payload.jokers as Partial<Record<JokerId, number>>) ?? {},
            akceGranted: typeof payload.akce === 'number' ? payload.akce : 0,
            akceBalance: profile.akce,
            inventory: { ...profile.jokers },
          };
        }
      } catch (err) {
        console.error('[DataStore] Supabase check tx error:', err);
      }
    }

    const granted: Partial<Record<JokerId, number>> = {};
    if (params.deltas) {
      for (const j of ALL_JOKERS) {
        const add = Math.max(0, Math.floor(params.deltas[j] ?? 0));
        if (add > 0) {
          profile.jokers[j] = (profile.jokers[j] ?? 0) + add;
          granted[j] = add;
        }
      }
    }

    const akceGranted = Math.max(0, Math.floor(params.akceDelta ?? 0));
    if (akceGranted > 0) {
      profile.akce = (profile.akce ?? 100) + akceGranted;
    }

    const nowIso = new Date().toISOString();
    profile.updatedAt = nowIso;

    this.data.rewardTransactions[txId] = {
      provider: params.provider,
      userId: params.userId,
      granted,
      akceGranted,
      createdAt: nowIso,
    };
    this.saveLocalData();

    if (this.supabase) {
      try {
        await this.supabase.from('reward_transactions').insert({
          transaction_id: txId,
          provider: params.provider,
          user_id: params.userId,
          reward_payload: { jokers: granted, akce: akceGranted },
        });

        await this.supabase.from('profiles').upsert({
          id: params.userId,
          username: profile.username,
          avatar_id: profile.avatarId,
          akce: profile.akce,
          trophies: profile.trophies,
          online_wins: profile.onlineWins,
          online_matches: profile.onlineMatches,
          updated_at: nowIso,
        });
        if (Object.keys(granted).length > 0) {
          const rows = ALL_JOKERS.map((j) => ({
            user_id: params.userId,
            joker_id: j,
            quantity: profile.jokers[j],
            updated_at: nowIso,
          }));
          await this.supabase
            .from('joker_inventory')
            .upsert(rows, { onConflict: 'user_id,joker_id' });
        }
      } catch (err) {
        console.error('[DataStore] Supabase claimRewardTransaction error:', err);
      }
    }

    return {
      alreadyProcessed: false,
      transactionId: txId,
      provider: params.provider,
      granted,
      akceGranted,
      akceBalance: profile.akce,
      inventory: { ...profile.jokers },
    };
  }

  async buyJokerWithAkce(params: {
    userId: string;
    jokerId: JokerId;
    quantity: number;
    unitPrice: number;
  }): Promise<BuyJokerResult> {
    const profile = this.ensureLocalProfile(params.userId);
    const qty = Math.min(Math.max(1, Math.floor(params.quantity)), 10);
    const cost = qty * params.unitPrice;

    if (profile.akce < cost) {
      return {
        ok: false,
        error: 'Yetersiz Akçe bakiyesi',
        jokerId: params.jokerId,
        quantity: qty,
        cost,
        akceBalance: profile.akce,
        inventory: { ...profile.jokers },
      };
    }

    profile.akce -= cost;
    profile.jokers[params.jokerId] = (profile.jokers[params.jokerId] ?? 0) + qty;
    const nowIso = new Date().toISOString();
    profile.updatedAt = nowIso;
    this.saveLocalData();

    if (this.supabase) {
      try {
        await this.supabase.from('profiles').upsert({
          id: params.userId,
          username: profile.username,
          avatar_id: profile.avatarId,
          akce: profile.akce,
          updated_at: nowIso,
        });
        await this.supabase.from('joker_inventory').upsert(
          {
            user_id: params.userId,
            joker_id: params.jokerId,
            quantity: profile.jokers[params.jokerId],
            updated_at: nowIso,
          },
          { onConflict: 'user_id,joker_id' },
        );
      } catch (err) {
        console.error('[DataStore] Supabase buyJokerWithAkce error:', err);
      }
    }

    return {
      ok: true,
      jokerId: params.jokerId,
      quantity: qty,
      cost,
      akceBalance: profile.akce,
      inventory: { ...profile.jokers },
    };
  }

  /**
   * Permanently deletes a player's profile, leaderboard entries, and reward records
   * (required for App Store Guideline 5.1.1(v) & KVKK/GDPR compliance).
   */
  async deleteProfile(userId: string): Promise<{
    ok: boolean;
    deletedLocal: boolean;
    deletedCloud: boolean;
  }> {
    const cleanId = userId.trim();
    if (!cleanId) {
      return { ok: false, deletedLocal: false, deletedCloud: false };
    }

    let deletedLocal = false;
    if (this.data.profiles[cleanId]) {
      delete this.data.profiles[cleanId];
      deletedLocal = true;
    }
    for (const [k, wk] of Object.entries(this.data.weeklyScores)) {
      if (wk.userId === cleanId) {
        delete this.data.weeklyScores[k];
        deletedLocal = true;
      }
    }
    for (const [k, dl] of Object.entries(this.data.dailyScores)) {
      if (dl.userId === cleanId) {
        delete this.data.dailyScores[k];
        deletedLocal = true;
      }
    }
    for (const [k, tx] of Object.entries(this.data.rewardTransactions)) {
      if (tx.userId === cleanId) {
        delete this.data.rewardTransactions[k];
        deletedLocal = true;
      }
    }
    this.saveLocalData();

    let deletedCloud = false;
    if (this.supabase) {
      try {
        await this.supabase.from('joker_inventory').delete().eq('user_id', cleanId);
        await this.supabase.from('weekly_scores').delete().eq('user_id', cleanId);
        await this.supabase.from('daily_scores').delete().eq('user_id', cleanId);
        await this.supabase
          .from('reward_transactions')
          .delete()
          .eq('user_id', cleanId);
        await this.supabase.from('profiles').delete().eq('id', cleanId);
        if (isUuid(cleanId)) {
          await this.supabase.auth.admin.deleteUser(cleanId);
        }
        deletedCloud = true;
      } catch (err) {
        console.error('[DataStore] Supabase deleteProfile error:', err);
      }
    }

    return { ok: true, deletedLocal, deletedCloud };
  }
}
