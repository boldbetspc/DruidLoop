-- DruidLoop additive schema only. Does NOT alter Eat Sattvic tables.
-- Safe to apply on the shared Supabase project.

create table if not exists public.druidloop_diet_packs (
  id text primary key,
  display_name text not null,
  version int not null default 1,
  pack jsonb not null,
  active boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.druidloop_user_prefs (
  user_id uuid primary key references auth.users(id) on delete cascade,
  selected_pack_ids text[] not null default '{vegetarian}',
  hard_floor_enforced boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.druidloop_scan_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  barcode text,
  product_name text,
  ingredients_text text,
  selected_pack_ids text[] not null default '{}',
  result jsonb not null,
  created_at timestamptz not null default now()
);

alter table public.druidloop_diet_packs enable row level security;
alter table public.druidloop_user_prefs enable row level security;
alter table public.druidloop_scan_history enable row level security;

-- Packs are readable by authenticated users (and anon if you prefer public packs).
create policy "druidloop_packs_read"
  on public.druidloop_diet_packs for select
  using (active = true);

create policy "druidloop_prefs_own"
  on public.druidloop_user_prefs for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "druidloop_history_own"
  on public.druidloop_scan_history for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
