-- =====================================================================
-- PartPulse — 0003 Row Level Security
-- Rule of thumb: clients may READ their own rows. All WRITES go through
-- the RPCs in 0002 (security definer) so business rules can't be skipped.
-- =====================================================================

alter table public.app_settings        enable row level security;
alter table public.profiles            enable row level security;
alter table public.user_roles          enable row level security;
alter table public.markets             enable row level security;
alter table public.vehicle_makes       enable row level security;
alter table public.vehicle_models      enable row level security;
alter table public.part_categories     enable row level security;
alter table public.vendor_profiles     enable row level security;
alter table public.vendor_categories   enable row level security;
alter table public.vendor_brands       enable row level security;
alter table public.vendor_documents    enable row level security;
alter table public.inventory_items     enable row level security;
alter table public.vehicles            enable row level security;
alter table public.part_requests       enable row level security;
alter table public.bids                enable row level security;
alter table public.matches             enable row level security;
alter table public.reviews             enable row level security;
alter table public.wallets             enable row level security;
alter table public.token_packages      enable row level security;
alter table public.payments            enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.token_lots          enable row level security;
alter table public.notifications       enable row level security;
alter table public.device_tokens       enable row level security;

-- Reference / config data: readable by any signed-in user
create policy read_settings   on public.app_settings    for select to authenticated using (true);
create policy read_markets    on public.markets         for select to authenticated using (true);
create policy read_makes      on public.vehicle_makes   for select to authenticated using (true);
create policy read_models     on public.vehicle_models  for select to authenticated using (true);
create policy read_categories on public.part_categories for select to authenticated using (true);
create policy read_packages   on public.token_packages  for select to authenticated using (active);

-- Own rows
create policy own_profile   on public.profiles   for select to authenticated using (id = auth.uid() or public.is_admin());
create policy own_roles     on public.user_roles for select to authenticated using (user_id = auth.uid());

create policy own_vendor_profile on public.vendor_profiles   for select to authenticated using (user_id = auth.uid() or public.is_admin());
create policy own_vendor_cats    on public.vendor_categories for select to authenticated using (vendor_id = auth.uid());
create policy own_vendor_brands  on public.vendor_brands     for select to authenticated using (vendor_id = auth.uid());
create policy own_vendor_docs    on public.vendor_documents  for select to authenticated using (vendor_id = auth.uid() or public.is_admin());

create policy own_inventory_read  on public.inventory_items for select to authenticated using (vendor_id = auth.uid());
create policy own_inventory_write on public.inventory_items for all    to authenticated
  using (vendor_id = auth.uid()) with check (vendor_id = auth.uid());

create policy own_vehicles   on public.vehicles      for select to authenticated using (customer_id = auth.uid());
create policy own_requests   on public.part_requests for select to authenticated using (customer_id = auth.uid());
create policy own_bids       on public.bids          for select to authenticated using (vendor_id = auth.uid());   -- customers use get_request_bids()
create policy own_matches    on public.matches       for select to authenticated using (auth.uid() in (customer_id, vendor_id));
create policy own_reviews    on public.reviews       for select to authenticated using (auth.uid() in (reviewer_id, reviewee_id));

create policy own_wallets on public.wallets for select to authenticated using (user_id = auth.uid());
create policy own_txns    on public.wallet_transactions for select to authenticated
  using (exists (select 1 from public.wallets w where w.id = wallet_id and w.user_id = auth.uid()));
create policy own_lots    on public.token_lots for select to authenticated
  using (exists (select 1 from public.wallets w where w.id = wallet_id and w.user_id = auth.uid()));
create policy own_payments on public.payments for select to authenticated using (user_id = auth.uid());

create policy own_notifications on public.notifications for select to authenticated using (user_id = auth.uid());
create policy own_devices       on public.device_tokens for select to authenticated using (user_id = auth.uid());

-- Public store directory: only safe columns of live (verified) stores.
-- No phone, WhatsApp or street address here.
create view public.public_stores as
  select vp.user_id as vendor_id, vp.business_name, vp.business_type, vp.established_year,
         vp.city, m.name as market, vp.delivery_radius, vp.rating_avg, vp.rating_count
  from public.vendor_profiles vp left join public.markets m on m.id = vp.market_id
  where vp.is_live;
grant select on public.public_stores to authenticated;

-- Lock down: no direct inserts/updates/deletes on business tables from the app.
revoke insert, update, delete on all tables in schema public from anon, authenticated;
grant insert, update, delete on public.inventory_items to authenticated;
revoke all on all tables in schema public from anon;

-- Internal helpers must not be callable from the app.
revoke execute on function public._wallet_credit(uuid, int, public.txn_type, uuid, text) from public, anon, authenticated;
revoke execute on function public._wallet_spend(uuid, int, public.txn_type, uuid, uuid, text) from public, anon, authenticated;
revoke execute on function public._notify(uuid, public.app_role, text, text, text, jsonb) from public, anon, authenticated;
revoke execute on function public.refresh_vendor_live(uuid) from public, anon, authenticated;
revoke execute on function public.expire_stale() from public, anon, authenticated;
revoke execute on function public._wallet_id(uuid, public.app_role) from public, anon, authenticated;
revoke execute on function public.credit_play_purchase(uuid, public.app_role, text, text, text, bigint, text, jsonb) from public, anon, authenticated;
grant  execute on function public.credit_play_purchase(uuid, public.app_role, text, text, text, bigint, text, jsonb) to service_role;
