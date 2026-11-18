-- =============================================================================
-- Sobat Ngaji - Supabase Schema (PostgreSQL 17)
-- Fully integrated with Supabase Auth (auth.users) & Row Level Security (RLS)
-- =============================================================================

create extension if not exists pgcrypto;

-- Helper trigger for automatic updated_at timestamp
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- 1. User Profiles (Connected to auth.users)
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  name text not null default 'Santri',
  avatar_seed text not null default 'Rayyan',
  learning_level text not null default 'beginner', -- beginner, intermediate, advanced
  streak_count int not null default 0,
  last_active_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_learning_level_valid check (
    learning_level in ('beginner', 'intermediate', 'advanced')
  )
);

drop trigger if exists on_profiles_updated on public.profiles;
create trigger on_profiles_updated
before update on public.profiles
for each row execute function public.handle_updated_at();

-- Auto create profile when new auth.user is created
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, name, avatar_seed)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data->>'avatar_seed', 'Rayyan')
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 2. User Preferences
-- -----------------------------------------------------------------------------
create table if not exists public.user_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  practice_level text not null default 'beginner',
  practice_mode text not null default 'phrases',
  audio_feedback_enabled boolean not null default true,
  daily_report_frequency text not null default 'weekly_sunday',
  reminder_enabled boolean not null default false,
  reminder_time time,
  mushaf_reading_format text not null default 'fifteen_lines', -- fifteen_lines, surah_flow
  evaluation_level text not null default 'intermediate',      -- beginner, intermediate, advanced
  updated_at timestamptz not null default now()
);

drop trigger if exists on_user_preferences_updated on public.user_preferences;
create trigger on_user_preferences_updated
before update on public.user_preferences
for each row execute function public.handle_updated_at();

-- -----------------------------------------------------------------------------
-- 3. Practice Items (Katalog Latihan & Audio Rujukan Qari)
-- -----------------------------------------------------------------------------
create table if not exists public.practice_items (
  id text primary key,
  surah_name text not null,
  surah_number int not null,
  ayah_label text not null,
  ayah_number_start int not null,
  ayah_number_end int not null,
  arabic_name text not null,
  arabic_text text not null,
  translation text not null,
  latin_hint text,
  focus text not null,
  level text not null default 'beginner',
  estimated_minutes int not null default 5,
  reference_audio_url text,
  reciter text,
  is_daily boolean not null default false,
  tags text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists practice_items_level_idx on public.practice_items(level);
create index if not exists practice_items_daily_idx on public.practice_items(is_daily) where is_daily = true;

-- -----------------------------------------------------------------------------
-- 4. Practice Sessions & Evaluations (Sesi Latihan Per Ayat)
-- -----------------------------------------------------------------------------
create table if not exists public.practice_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  practice_item_id text not null references public.practice_items(id),
  status text not null default 'completed',
  score int not null default 0,
  feedback_text text,
  phoneme_accuracy double precision,
  fluency_score double precision,
  started_at timestamptz not null default now(),
  completed_at timestamptz default now(),
  created_at timestamptz not null default now()
);

create index if not exists practice_sessions_user_idx on public.practice_sessions(user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 5. Full-Page Recitation Sessions (15-Baris Mushaf Pojok & Model Yasin)
-- -----------------------------------------------------------------------------
create table if not exists public.page_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  page_number int not null,
  status text not null default 'completed', -- started, completed, abandoned
  elapsed_seconds int not null default 0,
  composite_score int not null default 0,
  coverage_percent int not null default 0,
  cer double precision,
  per double precision,
  wer double precision,
  latency_ms int,
  total_reference_phonemes int,
  substituted_phonemes int,
  deleted_phonemes int,
  inserted_phonemes int,
  client_session_id text,
  device_platform text,
  device_model text,
  app_version text,
  started_at timestamptz not null default now(),
  completed_at timestamptz default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists page_sessions_user_idx on public.page_sessions(user_id, created_at desc);
create index if not exists page_sessions_page_idx on public.page_sessions(page_number);

-- Detail kata salah/kurang pas (Makhraj / Tajwid) untuk feed heatmap & radar huruf lemah
create table if not exists public.page_failed_words (
  id uuid primary key default gen_random_uuid(),
  page_session_id uuid not null references public.page_sessions(id) on delete cascade,
  location text not null,       -- Format: "surah:ayah:word"
  text_uthmani text not null,
  status text not null,         -- 'tajweedWarn', 'makhrajError'
  target_phonemes text not null,
  detected_phonemes text not null,
  weak_letter text,             -- Huruf hijaiyah target (misal: "ض", "ع")
  similarity double precision not null default 0.0,
  note text,
  created_at timestamptz not null default now()
);

create index if not exists page_failed_words_session_idx on public.page_failed_words(page_session_id);
create index if not exists page_failed_words_weak_letter_idx on public.page_failed_words(weak_letter);

-- -----------------------------------------------------------------------------
-- 6. Mushaf Bookmarks & Reading History
-- -----------------------------------------------------------------------------
create table if not exists public.mushaf_bookmarks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  page_number int not null,
  surah_number int not null,
  ayah_number int,
  category text not null default 'favorite', -- target_khatam, favorite, hafalan, setoran
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists mushaf_bookmarks_user_idx on public.mushaf_bookmarks(user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- ROW LEVEL SECURITY (RLS) POLICIES
-- -----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.user_preferences enable row level security;
alter table public.practice_items enable row level security;
alter table public.practice_sessions enable row level security;
alter table public.page_sessions enable row level security;
alter table public.page_failed_words enable row level security;
alter table public.mushaf_bookmarks enable row level security;

-- Profiles: user bisa baca & edit profile sendiri
create policy "Users can view own profile" on public.profiles
  for select using (auth.uid() = id);
create policy "Users can update own profile" on public.profiles
  for update using (auth.uid() = id);

-- User Preferences: user hanya akses miliknya
create policy "Users can view own preferences" on public.user_preferences
  for select using (auth.uid() = user_id);
create policy "Users can upsert own preferences" on public.user_preferences
  for all using (auth.uid() = user_id);

-- Practice Items: publik baca (semua user autentikasi)
create policy "Anyone can read practice items" on public.practice_items
  for select using (true);

-- Practice Sessions: user akses miliknya
create policy "Users manage own practice sessions" on public.practice_sessions
  for all using (auth.uid() = user_id);

-- Page Sessions: user akses miliknya
create policy "Users manage own page sessions" on public.page_sessions
  for all using (auth.uid() = user_id);

-- Page Failed Words: user akses kata dari sesi miliknya
create policy "Users view own failed words" on public.page_failed_words
  for select using (
    exists (
      select 1 from public.page_sessions
      where page_sessions.id = page_failed_words.page_session_id
      and page_sessions.user_id = auth.uid()
    )
  );

create policy "Users insert own failed words" on public.page_failed_words
  for insert with check (
    exists (
      select 1 from public.page_sessions
      where page_sessions.id = page_failed_words.page_session_id
      and page_sessions.user_id = auth.uid()
    )
  );

-- Mushaf Bookmarks: user akses bookmark sendiri
create policy "Users manage own bookmarks" on public.mushaf_bookmarks
  for all using (auth.uid() = user_id);
