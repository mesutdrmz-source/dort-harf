-- Dört Harf: Kelime Zinciri — Supabase (PostgreSQL) Schema (Phase 3)
-- Supports cloud profiles, Global / Weekly / Daily Word leaderboards,
-- server-authoritative joker inventory, AdMob SSV & RevenueCat idempotent ledger.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null default 'Misafir',
  avatar_id text not null default 'quill',
  akce integer not null default 100 check (akce >= 0),
  trophies integer not null default 0 check (trophies >= 0),
  online_wins integer not null default 0,
  online_matches integer not null default 0,
  best_free_chain integer not null default 0,
  total_words_produced integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.joker_inventory (
  user_id uuid not null references public.profiles(id) on delete cascade,
  joker_id text not null check (joker_id in ('pass', 'extra_time', 'double_letter', 'hint', 'pressure')),
  quantity integer not null default 3 check (quantity >= 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, joker_id)
);

create table if not exists public.daily_scores (
  date_key text not null, -- YYYY-MM-DD
  user_id uuid not null references public.profiles(id) on delete cascade,
  username text not null default 'Misafir',
  avatar_id text not null default 'quill',
  best_chain integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (date_key, user_id)
);

create table if not exists public.weekly_scores (
  week_key text not null, -- YYYY-Www (ISO week)
  user_id uuid not null references public.profiles(id) on delete cascade,
  username text not null default 'Misafir',
  avatar_id text not null default 'quill',
  trophies_gained integer not null default 0,
  wins integer not null default 0,
  matches integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (week_key, user_id)
);

create table if not exists public.match_history (
  id uuid primary key default gen_random_uuid(),
  mode text not null check (mode in ('quick', 'friend')),
  is_ranked boolean not null default true,
  player1_id uuid references public.profiles(id) on delete set null,
  player2_id uuid references public.profiles(id) on delete set null,
  vs_bot boolean not null default false,
  winner_id uuid references public.profiles(id) on delete set null,
  end_reason text not null,
  chain_words text[] not null default '{}',
  rounds_played integer not null default 1,
  created_at timestamptz not null default now()
);

create table if not exists public.reward_transactions (
  transaction_id text primary key,
  provider text not null check (provider in ('admob_ssv', 'revenuecat', 'dev_reward')),
  user_id text not null,
  reward_payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Indexes for fast leaderboards
create index if not exists idx_profiles_trophies on public.profiles (trophies desc, online_wins desc);
create index if not exists idx_weekly_scores_board on public.weekly_scores (week_key, trophies_gained desc, wins desc);
create index if not exists idx_daily_scores_board on public.daily_scores (date_key, best_chain desc);
create index if not exists idx_reward_tx_user on public.reward_transactions (user_id, created_at desc);

-- Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.joker_inventory enable row level security;
alter table public.daily_scores enable row level security;
alter table public.weekly_scores enable row level security;
alter table public.match_history enable row level security;
alter table public.reward_transactions enable row level security;

drop policy if exists "Profiles are readable for leaderboards" on public.profiles;
create policy "Profiles are readable for leaderboards"
  on public.profiles for select using (true);

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile"
  on public.profiles for insert with check (auth.uid() = id);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update using (auth.uid() = id);

drop policy if exists "Users can view own jokers" on public.joker_inventory;
create policy "Users can view own jokers"
  on public.joker_inventory for select using (auth.uid() = user_id);

drop policy if exists "Daily scores are readable for leaderboard" on public.daily_scores;
create policy "Daily scores are readable for leaderboard"
  on public.daily_scores for select using (true);

drop policy if exists "Weekly scores are readable for leaderboard" on public.weekly_scores;
create policy "Weekly scores are readable for leaderboard"
  on public.weekly_scores for select using (true);

drop policy if exists "Users can view own match history" on public.match_history;
create policy "Users can view own match history"
  on public.match_history for select using (auth.uid() = player1_id or auth.uid() = player2_id);
