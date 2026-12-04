-- =====================================================================
-- PartPulse — 0001 Schema
-- Target: Supabase (PostgreSQL 15+). Auth = Supabase Auth (Google).
-- All money/token rules live in the database (see 0002_functions.sql),
-- so a modified APK can never give itself tokens or see hidden data.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------
create type public.app_role            as enum ('customer', 'vendor', 'admin');
create type public.urgency_level       as enum ('urgent', 'normal', 'sourcing');
create type public.part_condition      as enum ('new', 'used', 'reconditioned', 'any');
create type public.request_status      as enum ('open', 'matched', 'expired', 'cancelled');
create type public.bid_status          as enum ('pending', 'accepted', 'rejected', 'expired', 'withdrawn');
create type public.match_status        as enum ('active', 'completed', 'cancelled');
create type public.vendor_status       as enum ('draft', 'pending_review', 'approved', 'rejected', 'suspended');
create type public.document_status     as enum ('pending', 'approved', 'rejected');
create type public.document_type       as enum (
  'fbr_ntn',             -- FBR NTN / Sales-tax registration certificate
  'secp_incorporation',  -- SECP certificate of incorporation
  'chamber_membership',  -- Chamber of Commerce membership
  'noc',                 -- NOC from market association / local authority
  'trade_license',       -- Municipal trade / shop licence
  'other'
);
create type public.delivery_radius     as enum ('local', 'provincial', 'nationwide', 'international');
create type public.txn_type            as enum (
  'signup_bonus', 'purchase', 'bid_spend', 'accept_spend', 'expiry', 'refund', 'admin_adjust'
);
create type public.payment_status      as enum ('pending', 'verified', 'failed', 'refunded');

-- ---------------------------------------------------------------------
-- App settings (single row). Change numbers here, not in the APK.
-- ---------------------------------------------------------------------
create table public.app_settings (
  id                     boolean primary key default true check (id),
  signup_bonus_tokens    int      not null default 50  check (signup_bonus_tokens >= 0),
  vendor_bid_cost        int      not null default 25  check (vendor_bid_cost >= 0),
  customer_accept_cost   int      not null default 5   check (customer_accept_cost >= 0),
  bid_ttl                interval not null default interval '3 days',
  request_ttl            interval not null default interval '3 days',
  token_ttl              interval not null default interval '60 days',
  currency               text     not null default 'PKR'
);
insert into public.app_settings default values;

-- ---------------------------------------------------------------------
-- Users
-- profiles.id == auth.users.id (one row per Google account)
-- ---------------------------------------------------------------------
create table public.profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  email         text not null,                       -- from Google, never editable
  full_name     text,
  phone         text unique,                         -- +923XXXXXXXXX, one account per number
  city          text,
  address       text,                                -- full street address (private)
  avatar_url    text,
  is_complete   boolean generated always as (
                  full_name is not null and phone is not null
                  and city is not null and address is not null
                ) stored,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  constraint phone_format check (phone is null or phone ~ '^\+923[0-9]{9}$')
);

create table public.user_roles (
  user_id    uuid not null references public.profiles(id) on delete cascade,
  role       public.app_role not null,
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

-- ---------------------------------------------------------------------
-- Reference data
-- ---------------------------------------------------------------------
create table public.markets (
  id      serial primary key,
  name    text not null,
  city    text not null,
  country text not null default 'PK',
  unique (name, city)
);

create table public.vehicle_makes (
  id   serial primary key,
  name text not null unique
);

create table public.vehicle_models (
  id      serial primary key,
  make_id int  not null references public.vehicle_makes(id) on delete cascade,
  name    text not null,
  unique (make_id, name)
);

create table public.part_categories (
  id   serial primary key,
  name text not null unique
);

-- ---------------------------------------------------------------------
-- Vendor store
-- ---------------------------------------------------------------------
create table public.vendor_profiles (
  user_id              uuid primary key references public.profiles(id) on delete cascade,
  business_name        text not null,
  business_type        text not null,
  established_year     int  check (established_year between 1900 and 2100),
  whatsapp             text unique check (whatsapp is null or whatsapp ~ '^\+923[0-9]{9}$'),
  market_id            int  references public.markets(id),
  city                 text,
  shop_address         text,
  delivery_radius      public.delivery_radius not null default 'local',
  delivery_time        text,
  inventory_size       text,
  conditions           public.part_condition[] not null default '{}',
  verification_status  public.vendor_status not null default 'draft',
  is_live              boolean not null default false,  -- maintained by refresh_vendor_live()
  rating_avg           numeric(3,2) not null default 0,
  rating_count         int not null default 0,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create table public.vendor_categories (
  vendor_id   uuid not null references public.vendor_profiles(user_id) on delete cascade,
  category_id int  not null references public.part_categories(id),
  primary key (vendor_id, category_id)
);

create table public.vendor_brands (
  vendor_id uuid not null references public.vendor_profiles(user_id) on delete cascade,
  make_id   int  not null references public.vehicle_makes(id),
  primary key (vendor_id, make_id)
);

create table public.vendor_documents (
  id               uuid primary key default gen_random_uuid(),
  vendor_id        uuid not null references public.vendor_profiles(user_id) on delete cascade,
  doc_type         public.document_type not null,
  storage_path     text not null,               -- path inside the private 'vendor-docs' bucket
  file_name        text,
  status           public.document_status not null default 'pending',
  rejection_reason text,
  reviewed_by      uuid references public.profiles(id),
  reviewed_at      timestamptz,
  uploaded_at      timestamptz not null default now()
);

create table public.inventory_items (
  id          uuid primary key default gen_random_uuid(),
  vendor_id   uuid not null references public.vendor_profiles(user_id) on delete cascade,
  category_id int references public.part_categories(id),
  item_name   text not null,
  condition   public.part_condition not null default 'new',
  quantity    int not null default 0 check (quantity >= 0),
  price       numeric(12,2),
  is_available boolean not null default true,
  created_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Customer side
-- ---------------------------------------------------------------------
create table public.vehicles (
  id          uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete cascade,
  make_id     int  not null references public.vehicle_makes(id),
  model_id    int  not null references public.vehicle_models(id),
  year        int  not null check (year between 1950 and 2100),
  trim        text,
  engine      text,
  created_at  timestamptz not null default now(),
  unique (customer_id, make_id, model_id, year, trim, engine)
);

create table public.part_requests (
  id                  uuid primary key default gen_random_uuid(),
  customer_id         uuid not null references public.profiles(id) on delete cascade,
  vehicle_id          uuid not null references public.vehicles(id),
  category_id         int  not null references public.part_categories(id),
  part_name           text not null,
  description         text,
  requested_condition public.part_condition not null default 'any',
  urgency             public.urgency_level not null default 'normal',
  broadcast_city      text,                   -- null = nationwide. Never the street address.
  status              public.request_status not null default 'open',
  created_at          timestamptz not null default now(),
  expires_at          timestamptz not null,
  matched_at          timestamptz
);

create table public.bids (
  id              uuid primary key default gen_random_uuid(),
  request_id      uuid not null references public.part_requests(id) on delete cascade,
  vendor_id       uuid not null references public.vendor_profiles(user_id) on delete cascade,
  price           numeric(12,2) not null check (price > 0),
  currency        text not null default 'PKR',
  condition       public.part_condition not null,
  availability    text not null,
  delivery_time   text,
  warranty_months int  not null default 0 check (warranty_months between 0 and 60),
  return_policy   text,
  note            text,
  tokens_spent    int  not null default 0,
  status          public.bid_status not null default 'pending',
  created_at      timestamptz not null default now(),
  expires_at      timestamptz not null,
  decided_at      timestamptz,
  unique (request_id, vendor_id)                -- one bid per vendor per request
);

create table public.matches (
  id           uuid primary key default gen_random_uuid(),
  request_id   uuid not null unique references public.part_requests(id),
  bid_id       uuid not null unique references public.bids(id),
  customer_id  uuid not null references public.profiles(id),
  vendor_id    uuid not null references public.vendor_profiles(user_id),
  agreed_price numeric(12,2) not null,
  status       public.match_status not null default 'active',
  accepted_at  timestamptz not null default now(),
  completed_at timestamptz
);

create table public.reviews (
  id          uuid primary key default gen_random_uuid(),
  match_id    uuid not null references public.matches(id) on delete cascade,
  reviewer_id uuid not null references public.profiles(id),
  reviewee_id uuid not null references public.profiles(id),
  rating      int  not null check (rating between 1 and 5),
  comment     text,
  created_at  timestamptz not null default now(),
  unique (match_id, reviewer_id)
);

-- ---------------------------------------------------------------------
-- Tokens (wallet = cached balance, token_lots = expiring batches,
-- wallet_transactions = permanent ledger, payments = Google Play receipts)
-- ---------------------------------------------------------------------
create table public.wallets (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references public.profiles(id) on delete cascade,
  role             public.app_role not null check (role in ('customer', 'vendor')),
  balance          int  not null default 0 check (balance >= 0),
  last_activity_at timestamptz not null default now(),
  created_at       timestamptz not null default now(),
  unique (user_id, role)
);

create table public.token_packages (
  product_id  text primary key,         -- same id as the Google Play in-app product
  tokens      int  not null check (tokens > 0),
  label       text not null,
  price_hint  text,                     -- shown only as fallback; real price comes from Play
  sort_order  int  not null default 0,
  active      boolean not null default true
);

create table public.payments (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references public.profiles(id),
  wallet_id      uuid not null references public.wallets(id),
  provider       text not null default 'google_play',
  product_id     text not null references public.token_packages(product_id),
  purchase_token text not null unique,  -- idempotency: a receipt can be credited once
  order_id       text,
  tokens         int  not null,
  price_micros   bigint,
  price_currency text,
  status         public.payment_status not null default 'pending',
  raw_response   jsonb,
  created_at     timestamptz not null default now(),
  verified_at    timestamptz
);

create table public.wallet_transactions (
  id            uuid primary key default gen_random_uuid(),
  wallet_id     uuid not null references public.wallets(id),
  type          public.txn_type not null,
  amount        int  not null,          -- +credit / -debit
  balance_after int  not null,
  bid_id        uuid references public.bids(id),
  match_id      uuid references public.matches(id),
  payment_id    uuid references public.payments(id),
  note          text,
  created_at    timestamptz not null default now()
);

create table public.token_lots (
  id             uuid primary key default gen_random_uuid(),
  wallet_id      uuid not null references public.wallets(id),
  transaction_id uuid not null references public.wallet_transactions(id),
  amount         int  not null check (amount > 0),
  remaining      int  not null check (remaining >= 0),
  expires_at     timestamptz not null,
  created_at     timestamptz not null default now(),
  check (remaining <= amount)
);

-- ---------------------------------------------------------------------
-- Notifications + push
-- ---------------------------------------------------------------------
create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  role       public.app_role,
  type       text not null,      -- new_bid, bid_accepted, bid_rejected, bid_expired, request_expired, new_request, doc_approved, doc_rejected, tokens_expired, tokens_credited
  title      text not null,
  body       text not null,
  data       jsonb not null default '{}',
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.device_tokens (
  token      text primary key,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  platform   text not null default 'android',
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Indexes for the hot paths
-- ---------------------------------------------------------------------
create index on public.part_requests (status, expires_at);
create index on public.part_requests (customer_id, created_at desc);
create index on public.part_requests (category_id) where status = 'open';
create index on public.bids (request_id, status);
create index on public.bids (vendor_id, created_at desc);
create index on public.bids (status, expires_at) where status = 'pending';
create index on public.matches (customer_id);
create index on public.matches (vendor_id);
create index on public.token_lots (wallet_id, expires_at) where remaining > 0;
create index on public.wallet_transactions (wallet_id, created_at desc);
create index on public.notifications (user_id, is_read, created_at desc);
create index on public.vendor_documents (status, uploaded_at);
create index on public.vendor_profiles (is_live);

-- updated_at helper
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;

create trigger profiles_touch        before update on public.profiles        for each row execute function public.touch_updated_at();
create trigger vendor_profiles_touch before update on public.vendor_profiles for each row execute function public.touch_updated_at();
