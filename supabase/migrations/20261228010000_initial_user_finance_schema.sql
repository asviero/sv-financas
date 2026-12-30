-- SV Finanças: schema inicial para contas e sincronização.
-- Execute no SQL Editor do Supabase com uma conta proprietária do projeto.
-- Todos os dados de negócio pertencem a auth.users e são protegidos por RLS.

create extension if not exists pgcrypto with schema extensions;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 80),
  currency_code text not null default 'BRL' check (currency_code ~ '^[A-Z]{3}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_id text not null,
  title text not null check (char_length(btrim(title)) between 1 and 160),
  category text not null check (char_length(btrim(category)) between 1 and 80),
  amount numeric(14,2) not null check (amount > 0),
  transaction_date date not null,
  is_income boolean not null default false,
  is_recurring boolean not null default false,
  recurrence_through date,
  recurrence_source_client_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, client_id)
);

create index if not exists transactions_user_date_idx
  on public.transactions (user_id, transaction_date desc);

create table if not exists public.financial_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_id text not null,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  target_amount numeric(14,2) not null check (target_amount > 0),
  saved_amount numeric(14,2) not null default 0 check (saved_amount >= 0),
  deadline date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, client_id),
  check (saved_amount <= target_amount)
);

create table if not exists public.category_budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category text not null check (char_length(btrim(category)) between 1 and 80),
  monthly_limit numeric(14,2) not null check (monthly_limit > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, category)
);

-- RLS: authenticated users can access only rows whose user_id matches their JWT.
alter table public.profiles enable row level security;
alter table public.transactions enable row level security;
alter table public.financial_goals enable row level security;
alter table public.category_budgets enable row level security;

 drop policy if exists profiles_select_own on public.profiles;
 drop policy if exists profiles_insert_own on public.profiles;
 drop policy if exists profiles_update_own on public.profiles;
 drop policy if exists transactions_manage_own on public.transactions;
 drop policy if exists goals_manage_own on public.financial_goals;
 drop policy if exists budgets_manage_own on public.category_budgets;

create policy profiles_select_own on public.profiles
  for select to authenticated using ((select auth.uid()) = user_id);
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy profiles_update_own on public.profiles
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy transactions_manage_own on public.transactions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy goals_manage_own on public.financial_goals
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy budgets_manage_own on public.category_budgets
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
  after insert on auth.users
  for each row execute function public.create_profile_for_new_user();

 drop trigger if exists profiles_set_updated_at on public.profiles;
 drop trigger if exists transactions_set_updated_at on public.transactions;
 drop trigger if exists goals_set_updated_at on public.financial_goals;
 drop trigger if exists budgets_set_updated_at on public.category_budgets;
create trigger profiles_set_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger transactions_set_updated_at before update on public.transactions
  for each row execute function public.set_updated_at();
create trigger goals_set_updated_at before update on public.financial_goals
  for each row execute function public.set_updated_at();
create trigger budgets_set_updated_at before update on public.category_budgets
  for each row execute function public.set_updated_at();

-- Do not add a service_role key to the Flutter app. Use the public/publishable
-- key with the signed-in user's JWT so these RLS policies remain enforced.
