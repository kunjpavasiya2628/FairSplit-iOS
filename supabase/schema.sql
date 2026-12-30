-- =====================================================================
-- FairSplit — Complete PostgreSQL Schema for Supabase (EU Frankfurt)
-- 100% Free, Multi-User, GDPR-Safe Splitwise Alternative
-- All money amounts stored strictly as BIGINT integer cents!
-- =====================================================================

create extension if not exists "pgcrypto";

-- 1. Profiles
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  email text unique,
  avatar_url text,
  default_currency char(3) not null default 'EUR',
  language_code char(2) not null default 'en',
  iban text,
  bic text,
  account_holder text,
  paypal_me_handle text,
  is_ghost boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. Friendships
create table if not exists friendships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  friend_id uuid not null references profiles(id) on delete cascade,
  status text not null default 'accepted' check (status in ('pending','accepted','blocked')),
  created_at timestamptz not null default now(),
  unique (user_id, friend_id),
  check (user_id <> friend_id)
);

-- 3. Groups
create table if not exists groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  group_type text not null default 'home' check (group_type in ('home','trip','couple','event','other')),
  icon_name text not null default 'house.fill',
  color_hex text not null default '#14B892',
  default_currency char(3) not null default 'EUR',
  simplify_debts boolean not null default true,
  invite_code text unique not null default encode(gen_random_bytes(5), 'hex'),
  is_archived boolean not null default false,
  created_by uuid not null references profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 4. Group Members
create table if not exists group_members (
  group_id uuid not null references groups(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('admin','member')),
  default_weight numeric(10,4) not null default 1.0,
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

-- 5. Categories
create table if not exists categories (
  id serial primary key,
  key text unique not null,
  label_en text not null,
  label_de text not null,
  sf_symbol text not null,
  color_hex text not null
);

insert into categories (key, label_en, label_de, sf_symbol, color_hex) values
  ('groceries',     'Groceries',    'Einkauf',     'cart.fill',           '#14B892'),
  ('rent',          'Rent & Bills', 'Miete',       'house.fill',          '#6366F1'),
  ('utilities',     'Utilities',    'Nebenkosten', 'bolt.fill',           '#F59E0B'),
  ('dining',        'Dining Out',   'Essen gehen', 'fork.knife',          '#F97316'),
  ('transport',     'Transport',    'Transport',   'tram.fill',           '#8B5CF6'),
  ('pfand',         'Pfand Return', 'Pfand',       'arrow.3.trianglepath','#10B981'),
  ('internet',      'Internet',     'Internet',    'wifi',                '#3B82F6'),
  ('travel',        'Travel',       'Reise',       'airplane',            '#0EA5E9'),
  ('entertainment', 'Fun & Events', 'Freizeit',    'ticket.fill',         '#EC4899'),
  ('other',         'Other',        'Sonstiges',   'tag.fill',            '#64748B')
on conflict (key) do nothing;

-- 6. Recurring Rules
create table if not exists recurring_rules (
  id uuid primary key default gen_random_uuid(),
  group_id uuid references groups(id) on delete cascade,
  created_by uuid not null references profiles(id),
  frequency text not null check (frequency in ('daily','weekly','biweekly','monthly','yearly')),
  next_run_date date not null,
  template_json jsonb not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 7. Expenses
create table if not exists expenses (
  id uuid primary key default gen_random_uuid(),
  group_id uuid references groups(id) on delete cascade,
  category_id int references categories(id),
  title text not null,
  notes text,
  amount_cents bigint not null check (amount_cents > 0),
  currency char(3) not null default 'EUR',
  fx_rate_to_base numeric(14,6) not null default 1.0,
  base_currency char(3) not null default 'EUR',
  base_amount_cents bigint not null,
  is_refund boolean not null default false,
  split_type text not null check (split_type in ('equal','exact','percent','shares','adjustment','itemized')),
  receipt_path text,
  expense_date date not null default current_date,
  recurring_rule_id uuid references recurring_rules(id) on delete set null,
  created_by uuid not null references profiles(id),
  updated_by uuid references profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index if not exists idx_expenses_group_date on expenses (group_id, expense_date desc) where deleted_at is null;
create index if not exists idx_expenses_date on expenses (expense_date desc) where deleted_at is null;

-- 8. Expense Payers (Multiple Payers supported!)
create table if not exists expense_payers (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references expenses(id) on delete cascade,
  user_id uuid not null references profiles(id),
  paid_cents bigint not null check (paid_cents >= 0),
  unique (expense_id, user_id)
);

-- 9. Expense Splits
create table if not exists expense_splits (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references expenses(id) on delete cascade,
  user_id uuid not null references profiles(id),
  owed_cents bigint not null check (owed_cents >= 0),
  split_input numeric(12,4),
  unique (expense_id, user_id)
);

-- 10. Itemized Receipt Items
create table if not exists expense_items (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references expenses(id) on delete cascade,
  name text not null,
  price_cents bigint not null,
  item_kind text not null default 'item' check (item_kind in ('item','tax','tip','discount','pfand'))
);

create table if not exists expense_item_assignments (
  item_id uuid not null references expense_items(id) on delete cascade,
  user_id uuid not null references profiles(id),
  weight numeric(8,4) not null default 1.0,
  primary key (item_id, user_id)
);

-- 11. Settlements
create table if not exists settlements (
  id uuid primary key default gen_random_uuid(),
  group_id uuid references groups(id) on delete cascade,
  from_user_id uuid not null references profiles(id),
  to_user_id uuid not null references profiles(id),
  amount_cents bigint not null check (amount_cents > 0),
  currency char(3) not null default 'EUR',
  method text not null default 'sepa' check (method in ('sepa','girocode','paypal','cash','other')),
  note text,
  settled_at timestamptz not null default now(),
  created_by uuid not null references profiles(id),
  deleted_at timestamptz,
  check (from_user_id <> to_user_id)
);

-- 12. Comments
create table if not exists expense_comments (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references expenses(id) on delete cascade,
  user_id uuid not null references profiles(id),
  body text not null,
  created_at timestamptz not null default now()
);

-- 13. Activity Logs
create table if not exists activity_logs (
  id uuid primary key default gen_random_uuid(),
  group_id uuid references groups(id) on delete cascade,
  actor_id uuid not null references profiles(id),
  action_type text not null,
  entity_id uuid,
  summary_json jsonb not null,
  created_at timestamptz not null default now()
);

-- 14. Cached FX Rates
create table if not exists fx_rates (
  rate_date date not null,
  base char(3) not null default 'EUR',
  target char(3) not null,
  rate numeric(14,6) not null,
  primary key (rate_date, base, target)
);

-- 15. APNs Push Tokens
create table if not exists device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  apns_token text not null unique,
  environment text not null default 'production' check (environment in ('sandbox','production')),
  updated_at timestamptz not null default now()
);

-- =====================================================================
-- Row-Level Security (RLS)
-- =====================================================================

create or replace function is_group_member(gid uuid)
returns boolean language sql security definer stable as $$
  select exists (
    select 1 from group_members
    where group_id = gid and user_id = auth.uid()
  );
$$;

alter table profiles enable row level security;
alter table friendships enable row level security;
alter table groups enable row level security;
alter table group_members enable row level security;
alter table expenses enable row level security;
alter table expense_payers enable row level security;
alter table expense_splits enable row level security;
alter table expense_items enable row level security;
alter table expense_item_assignments enable row level security;
alter table settlements enable row level security;
alter table expense_comments enable row level security;
alter table activity_logs enable row level security;
alter table recurring_rules enable row level security;
alter table device_tokens enable row level security;

create policy "profiles_select_authenticated" on profiles for select to authenticated using (true);
create policy "profiles_update_own" on profiles for update to authenticated using (auth.uid() = id);
create policy "profiles_insert_own" on profiles for insert to authenticated with check (auth.uid() = id);

create policy "groups_select_member" on groups for select to authenticated using (is_group_member(id) or created_by = auth.uid());
create policy "groups_insert_auth" on groups for insert to authenticated with check (auth.uid() = created_by);
create policy "groups_update_member" on groups for update to authenticated using (is_group_member(id));

create policy "gm_select_member" on group_members for select to authenticated using (is_group_member(group_id) or user_id = auth.uid());
create policy "gm_insert_member" on group_members for insert to authenticated with check (user_id = auth.uid() or is_group_member(group_id));

create policy "expenses_member_rw" on expenses for all to authenticated
  using (group_id is null and created_by = auth.uid() or is_group_member(group_id))
  with check (group_id is null and created_by = auth.uid() or is_group_member(group_id));

create policy "settlements_member_rw" on settlements for all to authenticated
  using (is_group_member(group_id) or from_user_id = auth.uid() or to_user_id = auth.uid())
  with check (is_group_member(group_id) or from_user_id = auth.uid() or to_user_id = auth.uid());

create policy "activity_member_read" on activity_logs for select to authenticated
  using (is_group_member(group_id) or actor_id = auth.uid());
create policy "activity_member_insert" on activity_logs for insert to authenticated
  with check (auth.uid() = actor_id);

create policy "tokens_own" on device_tokens for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Private storage bucket for receipts
insert into storage.buckets (id, name, public)
values ('receipts', 'receipts', false)
on conflict (id) do nothing;
