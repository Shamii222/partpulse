-- =====================================================================
-- PartPulse — 0002 Business logic (RPCs called from the Flutter app)
-- Every write goes through these SECURITY DEFINER functions. Clients have
-- read-only access to their own rows (see 0003_rls.sql).
-- Errors are raised with a short CODE in the message so the app can map
-- them to friendly text: NOT_AUTHENTICATED, PROFILE_INCOMPLETE,
-- ROLE_REQUIRED, INSUFFICIENT_TOKENS, VENDOR_NOT_LIVE, REQUEST_CLOSED,
-- BID_CLOSED, ALREADY_BID, FIELD_LOCKED, NOT_ALLOWED, INVALID_INPUT.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------
create or replace function public._uid() returns uuid
language plpgsql stable as $$
declare v uuid := auth.uid();
begin
  if v is null then raise exception 'NOT_AUTHENTICATED'; end if;
  return v;
end $$;

create or replace function public.is_admin(p_user uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from user_roles where user_id = p_user and role = 'admin');
$$;

create or replace function public._settings() returns public.app_settings
language sql stable as $$ select * from public.app_settings where id $$;

create or replace function public._require_role(p_role public.app_role) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _uid();
begin
  if not exists (select 1 from user_roles where user_id = v_uid and role = p_role) then
    raise exception 'ROLE_REQUIRED: %', p_role;
  end if;
  return v_uid;
end $$;

create or replace function public._notify(p_user uuid, p_role public.app_role, p_type text,
                                          p_title text, p_body text, p_data jsonb default '{}')
returns void language sql security definer set search_path = public as $$
  insert into notifications (user_id, role, type, title, body, data)
  values (p_user, p_role, p_type, p_title, p_body, coalesce(p_data, '{}'));
$$;

create or replace function public._normalize_pk_phone(p text) returns text
language plpgsql immutable as $$
declare d text := regexp_replace(coalesce(p, ''), '[^0-9]', '', 'g');
begin
  if d = '' then return null; end if;
  if d like '0092%' then d := substr(d, 5);
  elsif d like '92%' then d := substr(d, 3);
  elsif d like '0%' then d := substr(d, 2);
  end if;
  if d !~ '^3[0-9]{9}$' then raise exception 'INVALID_INPUT: phone must be a Pakistani mobile number'; end if;
  return '+92' || d;
end $$;

-- ---------------------------------------------------------------------
-- Wallet internals (never exposed to clients)
-- ---------------------------------------------------------------------
create or replace function public._available_tokens(p_wallet uuid) returns int
language sql stable as $$
  select coalesce(sum(remaining), 0)::int from public.token_lots
  where wallet_id = p_wallet and remaining > 0 and expires_at > now();
$$;

create or replace function public._wallet_credit(p_wallet uuid, p_amount int, p_type public.txn_type,
                                                 p_payment uuid default null, p_note text default null)
returns int language plpgsql security definer set search_path = public as $$
declare v_txn uuid; v_bal int;
begin
  if p_amount <= 0 then raise exception 'INVALID_INPUT: credit must be positive'; end if;
  perform 1 from wallets where id = p_wallet for update;
  v_bal := _available_tokens(p_wallet) + p_amount;
  insert into wallet_transactions (wallet_id, type, amount, balance_after, payment_id, note)
  values (p_wallet, p_type, p_amount, v_bal, p_payment, p_note) returning id into v_txn;
  insert into token_lots (wallet_id, transaction_id, amount, remaining, expires_at)
  values (p_wallet, v_txn, p_amount, p_amount, now() + (_settings()).token_ttl);
  update wallets set balance = v_bal, last_activity_at = now() where id = p_wallet;
  return v_bal;
end $$;

-- Spends oldest-expiring tokens first (FIFO). Expired lots can never be spent,
-- even if the expiry job has not run yet.
create or replace function public._wallet_spend(p_wallet uuid, p_amount int, p_type public.txn_type,
                                                p_bid uuid default null, p_match uuid default null,
                                                p_note text default null)
returns int language plpgsql security definer set search_path = public as $$
declare v_avail int; v_left int := p_amount; r record; v_take int; v_bal int;
begin
  if p_amount = 0 then return _available_tokens(p_wallet); end if;
  perform 1 from wallets where id = p_wallet for update;
  v_avail := _available_tokens(p_wallet);
  if v_avail < p_amount then
    raise exception 'INSUFFICIENT_TOKENS: need %, have %', p_amount, v_avail;
  end if;
  for r in select id, remaining from token_lots
           where wallet_id = p_wallet and remaining > 0 and expires_at > now()
           order by expires_at, created_at for update
  loop
    exit when v_left = 0;
    v_take := least(r.remaining, v_left);
    update token_lots set remaining = remaining - v_take where id = r.id;
    v_left := v_left - v_take;
  end loop;
  v_bal := v_avail - p_amount;
  update wallets set balance = v_bal, last_activity_at = now() where id = p_wallet;
  insert into wallet_transactions (wallet_id, type, amount, balance_after, bid_id, match_id, note)
  values (p_wallet, p_type, -p_amount, v_bal, p_bid, p_match, p_note);
  return v_bal;
end $$;

create or replace function public._wallet_id(p_user uuid, p_role public.app_role) returns uuid
language sql stable security definer set search_path = public as $$
  select id from wallets where user_id = p_user and role = p_role;
$$;

-- ---------------------------------------------------------------------
-- Auth hook: create the profile row when a Google user signs up
-- ---------------------------------------------------------------------
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, email, full_name, avatar_url)
  values (new.id, coalesce(new.email, ''),
          nullif(new.raw_user_meta_data->>'full_name', ''),
          nullif(new.raw_user_meta_data->>'avatar_url', ''))
  on conflict (id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- Profile
-- ---------------------------------------------------------------------
-- First-time setup AND later edits. Email is never editable (it is the
-- Google identity). For vendors under review/approved, phone and address
-- are locked so a vendor cannot change contact details after customers
-- start trusting the store.
create or replace function public.update_my_profile(p_full_name text, p_phone text, p_city text, p_address text)
returns public.profiles language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _uid(); v_old profiles; v_new profiles; v_phone text; v_locked boolean;
begin
  select * into v_old from profiles where id = v_uid for update;
  if not found then raise exception 'NOT_AUTHENTICATED'; end if;

  if coalesce(trim(p_full_name), '') = '' or coalesce(trim(p_city), '') = '' or coalesce(trim(p_address), '') = '' then
    raise exception 'INVALID_INPUT: name, phone, city and address are required';
  end if;
  v_phone := _normalize_pk_phone(p_phone);
  if v_phone is null then raise exception 'INVALID_INPUT: name, phone, city and address are required'; end if;

  select exists (select 1 from vendor_profiles
                 where user_id = v_uid and verification_status in ('pending_review', 'approved', 'suspended'))
    into v_locked;
  if v_locked and (v_phone is distinct from v_old.phone or trim(p_address) is distinct from v_old.address) then
    raise exception 'FIELD_LOCKED: phone and address cannot be changed after store verification. Contact support.';
  end if;

  update profiles set full_name = trim(p_full_name), phone = v_phone,
                      city = trim(p_city), address = trim(p_address)
  where id = v_uid returning * into v_new;
  return v_new;
exception when unique_violation then
  raise exception 'INVALID_INPUT: this phone number is already used by another account';
end $$;

-- Adds a role to the account and gives the one-time signup bonus wallet.
create or replace function public.activate_role(p_role public.app_role)
returns public.wallets language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _uid(); v_wallet wallets;
begin
  if p_role not in ('customer', 'vendor') then raise exception 'NOT_ALLOWED'; end if;
  if not (select is_complete from profiles where id = v_uid) then raise exception 'PROFILE_INCOMPLETE'; end if;

  insert into user_roles (user_id, role) values (v_uid, p_role) on conflict do nothing;

  select * into v_wallet from wallets where user_id = v_uid and role = p_role;
  if not found then
    insert into wallets (user_id, role) values (v_uid, p_role) returning * into v_wallet;
    if (_settings()).signup_bonus_tokens > 0 then
      perform _wallet_credit(v_wallet.id, (_settings()).signup_bonus_tokens, 'signup_bonus', null, 'Welcome bonus');
    end if;
    select * into v_wallet from wallets where id = v_wallet.id;
  end if;
  return v_wallet;
end $$;

-- ---------------------------------------------------------------------
-- Vendor store
-- ---------------------------------------------------------------------
create or replace function public.refresh_vendor_live(p_vendor uuid) returns boolean
language plpgsql security definer set search_path = public as $$
declare v_live boolean;
begin
  select (vp.verification_status = 'approved'
          and vp.whatsapp is not null
          and coalesce(vp.shop_address, '') <> ''
          and coalesce(p.address, '') <> ''
          and exists (select 1 from vendor_categories vc where vc.vendor_id = vp.user_id)
          and exists (select 1 from vendor_documents d where d.vendor_id = vp.user_id and d.status = 'approved'))
    into v_live
  from vendor_profiles vp join profiles p on p.id = vp.user_id
  where vp.user_id = p_vendor;
  update vendor_profiles set is_live = coalesce(v_live, false) where user_id = p_vendor;
  return coalesce(v_live, false);
end $$;

create or replace function public.save_vendor_profile(
  p_business_name text, p_business_type text, p_established_year int, p_whatsapp text,
  p_market text, p_city text, p_shop_address text, p_delivery_radius public.delivery_radius,
  p_delivery_time text, p_inventory_size text, p_conditions public.part_condition[],
  p_categories text[], p_brands text[])
returns public.vendor_profiles language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_old vendor_profiles; v_new vendor_profiles;
        v_whatsapp text := _normalize_pk_phone(p_whatsapp); v_market int; v_locked boolean := false;
begin
  if coalesce(trim(p_business_name), '') = '' or v_whatsapp is null
     or coalesce(trim(p_shop_address), '') = '' or coalesce(trim(p_city), '') = '' then
    raise exception 'INVALID_INPUT: business name, WhatsApp, city and shop address are required';
  end if;
  if coalesce(array_length(p_categories, 1), 0) = 0 then
    raise exception 'INVALID_INPUT: pick at least one part category';
  end if;

  if coalesce(trim(p_market), '') <> '' then
    insert into markets (name, city) values (trim(p_market), trim(p_city)) on conflict (name, city) do nothing;
    select id into v_market from markets where name = trim(p_market) and city = trim(p_city);
  end if;

  select * into v_old from vendor_profiles where user_id = v_uid for update;
  if found then
    v_locked := v_old.verification_status in ('pending_review', 'approved', 'suspended');
    if v_locked and (v_whatsapp is distinct from v_old.whatsapp
                     or trim(p_shop_address) is distinct from v_old.shop_address
                     or trim(p_city) is distinct from v_old.city
                     or trim(p_business_name) is distinct from v_old.business_name) then
      raise exception 'FIELD_LOCKED: business name, WhatsApp, city and shop address are locked after verification';
    end if;
    update vendor_profiles set
      business_type = p_business_type, established_year = p_established_year,
      business_name = trim(p_business_name), whatsapp = v_whatsapp, city = trim(p_city),
      shop_address = trim(p_shop_address), market_id = coalesce(v_market, market_id),
      delivery_radius = p_delivery_radius, delivery_time = p_delivery_time,
      inventory_size = p_inventory_size, conditions = coalesce(p_conditions, '{}')
    where user_id = v_uid returning * into v_new;
  else
    insert into vendor_profiles (user_id, business_name, business_type, established_year, whatsapp,
                                 market_id, city, shop_address, delivery_radius, delivery_time,
                                 inventory_size, conditions)
    values (v_uid, trim(p_business_name), p_business_type, p_established_year, v_whatsapp,
            v_market, trim(p_city), trim(p_shop_address), p_delivery_radius, p_delivery_time,
            p_inventory_size, coalesce(p_conditions, '{}'))
    returning * into v_new;
  end if;

  -- categories / brands (created on the fly if the app sends a new name)
  delete from vendor_categories where vendor_id = v_uid;
  insert into part_categories (name) select distinct trim(c) from unnest(p_categories) c where trim(c) <> ''
    on conflict (name) do nothing;
  insert into vendor_categories (vendor_id, category_id)
    select v_uid, pc.id from part_categories pc where pc.name in (select trim(c) from unnest(p_categories) c);

  delete from vendor_brands where vendor_id = v_uid;
  if coalesce(array_length(p_brands, 1), 0) > 0 then
    insert into vehicle_makes (name) select distinct trim(b) from unnest(p_brands) b where trim(b) <> ''
      on conflict (name) do nothing;
    insert into vendor_brands (vendor_id, make_id)
      select v_uid, vm.id from vehicle_makes vm where vm.name in (select trim(b) from unnest(p_brands) b);
  end if;

  perform refresh_vendor_live(v_uid);
  select * into v_new from vendor_profiles where user_id = v_uid;
  return v_new;
exception when unique_violation then
  raise exception 'INVALID_INPUT: this WhatsApp number is already registered to another store';
end $$;

-- Called after the app uploaded the file to storage bucket 'vendor-docs'
-- at path '<user_id>/<file>'. Puts the store into the admin review queue.
create or replace function public.submit_vendor_document(p_doc_type public.document_type, p_storage_path text, p_file_name text)
returns public.vendor_documents language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_doc vendor_documents;
begin
  if not exists (select 1 from vendor_profiles where user_id = v_uid) then
    raise exception 'INVALID_INPUT: save the store profile first';
  end if;
  if split_part(p_storage_path, '/', 1) <> v_uid::text then
    raise exception 'NOT_ALLOWED: document must be uploaded to your own folder';
  end if;
  insert into vendor_documents (vendor_id, doc_type, storage_path, file_name)
  values (v_uid, p_doc_type, p_storage_path, p_file_name) returning * into v_doc;
  update vendor_profiles set verification_status = 'pending_review'
  where user_id = v_uid and verification_status in ('draft', 'rejected');
  return v_doc;
end $$;

-- Admin panel (or Supabase dashboard) approves/rejects documents.
create or replace function public.admin_review_document(p_doc uuid, p_approve boolean, p_reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare v_admin uuid := _uid(); v_vendor uuid;
begin
  if not is_admin(v_admin) then raise exception 'NOT_ALLOWED'; end if;
  update vendor_documents set status = case when p_approve then 'approved'::document_status else 'rejected' end,
         rejection_reason = case when p_approve then null else p_reason end,
         reviewed_by = v_admin, reviewed_at = now()
  where id = p_doc returning vendor_id into v_vendor;
  if v_vendor is null then raise exception 'INVALID_INPUT: document not found'; end if;

  if p_approve then
    update vendor_profiles set verification_status = 'approved' where user_id = v_vendor;
    perform _notify(v_vendor, 'vendor', 'doc_approved', 'Store verified',
                    'Your business document was approved. Your store is now live.');
  else
    update vendor_profiles set verification_status = 'rejected'
    where user_id = v_vendor
      and not exists (select 1 from vendor_documents where vendor_id = v_vendor and status = 'approved');
    perform _notify(v_vendor, 'vendor', 'doc_rejected', 'Document rejected',
                    coalesce(p_reason, 'Please upload a clear, valid business registration document.'));
  end if;
  perform refresh_vendor_live(v_vendor);
end $$;

-- ---------------------------------------------------------------------
-- Customer requests
-- ---------------------------------------------------------------------
create or replace function public.create_request(
  p_make text, p_model text, p_year int, p_trim text, p_engine text,
  p_category text, p_part_name text, p_description text,
  p_condition public.part_condition, p_urgency public.urgency_level, p_broadcast_city text)
returns public.part_requests language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('customer'); v_make int; v_model int; v_cat int; v_vehicle uuid;
        v_req part_requests; v_city text := nullif(trim(coalesce(p_broadcast_city, '')), '');
begin
  if coalesce(trim(p_make), '') = '' or coalesce(trim(p_model), '') = '' or p_year is null
     or coalesce(trim(p_part_name), '') = '' or coalesce(trim(p_category), '') = '' then
    raise exception 'INVALID_INPUT: make, model, year, category and part are required';
  end if;
  if v_city = 'Nationwide' then v_city := null; end if;

  insert into vehicle_makes (name) values (trim(p_make)) on conflict (name) do nothing;
  select id into v_make from vehicle_makes where name = trim(p_make);
  insert into vehicle_models (make_id, name) values (v_make, trim(p_model)) on conflict do nothing;
  select id into v_model from vehicle_models where make_id = v_make and name = trim(p_model);
  insert into part_categories (name) values (trim(p_category)) on conflict (name) do nothing;
  select id into v_cat from part_categories where name = trim(p_category);

  select id into v_vehicle from vehicles
   where customer_id = v_uid and make_id = v_make and model_id = v_model and year = p_year
     and trim is not distinct from nullif(trim(p_trim), '') and engine is not distinct from nullif(trim(p_engine), '');
  if v_vehicle is null then
    insert into vehicles (customer_id, make_id, model_id, year, trim, engine)
    values (v_uid, v_make, v_model, p_year, nullif(trim(p_trim), ''), nullif(trim(p_engine), ''))
    returning id into v_vehicle;
  end if;

  insert into part_requests (customer_id, vehicle_id, category_id, part_name, description,
                             requested_condition, urgency, broadcast_city, expires_at)
  values (v_uid, v_vehicle, v_cat, trim(p_part_name), p_description,
          coalesce(p_condition, 'any'), coalesce(p_urgency, 'normal'), v_city,
          now() + (_settings()).request_ttl)
  returning * into v_req;

  -- tell matching live vendors (no customer details in the message)
  insert into notifications (user_id, role, type, title, body, data)
  select vp.user_id, 'vendor', 'new_request', 'New matching request',
         format('%s for %s %s %s', v_req.part_name, p_year, trim(p_make), trim(p_model)),
         jsonb_build_object('request_id', v_req.id)
  from vendor_profiles vp
  where vp.is_live and vp.user_id <> v_uid
    and exists (select 1 from vendor_categories vc where vc.vendor_id = vp.user_id and vc.category_id = v_cat)
    and (not exists (select 1 from vendor_brands vb where vb.vendor_id = vp.user_id)
         or exists (select 1 from vendor_brands vb where vb.vendor_id = vp.user_id and vb.make_id = v_make))
    and (v_city is null or vp.city = v_city or vp.delivery_radius <> 'local');

  return v_req;
end $$;

create or replace function public.cancel_request(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('customer');
begin
  update part_requests set status = 'cancelled' where id = p_request and customer_id = v_uid and status = 'open';
  if not found then raise exception 'REQUEST_CLOSED'; end if;
  update bids set status = 'rejected', decided_at = now() where request_id = p_request and status = 'pending';
end $$;

-- Customer's own requests with live bid counts (only bids still in their 3-day window).
create or replace function public.my_requests()
returns table (id uuid, part_name text, category text, vehicle text, requested_condition public.part_condition,
               urgency public.urgency_level, broadcast_city text, status public.request_status,
               created_at timestamptz, expires_at timestamptz, active_bids int, match_id uuid)
language sql stable security definer set search_path = public as $$
  select r.id, r.part_name, pc.name, format('%s %s %s', v.year, mk.name, md.name),
         r.requested_condition, r.urgency, r.broadcast_city,
         case when r.status = 'open' and r.expires_at <= now() then 'expired'::request_status else r.status end,
         r.created_at, r.expires_at,
         (select count(*)::int from bids b where b.request_id = r.id and b.status = 'pending' and b.expires_at > now()),
         m.id
  from part_requests r
  join vehicles v on v.id = r.vehicle_id
  join vehicle_makes mk on mk.id = v.make_id
  join vehicle_models md on md.id = v.model_id
  join part_categories pc on pc.id = r.category_id
  left join matches m on m.request_id = r.id
  where r.customer_id = auth.uid()
    and (r.status in ('open', 'matched') )
    and (r.status = 'matched' or r.expires_at > now())
  order by r.created_at desc;
$$;

-- Bids shown to the customer: anonymous "Vendor A/B/C", no name/phone/address.
create or replace function public.get_request_bids(p_request uuid)
returns table (bid_id uuid, vendor_label text, price numeric, currency text, condition public.part_condition,
               availability text, delivery_time text, warranty_months int, return_policy text, note text,
               vendor_rating numeric, vendor_reviews int, vendor_verified boolean, status public.bid_status,
               created_at timestamptz, expires_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _uid();
begin
  if not exists (select 1 from part_requests where id = p_request and customer_id = v_uid) then
    raise exception 'NOT_ALLOWED';
  end if;
  return query
  with labelled as (
    select b.*, row_number() over (order by b.created_at, b.id) as n
    from bids b where b.request_id = p_request
  )
  select l.id,
         case when l.n <= 26 then 'Vendor ' || chr(64 + l.n::int) else 'Vendor ' || l.n end,
         l.price, l.currency, l.condition, l.availability, l.delivery_time, l.warranty_months,
         l.return_policy, l.note, vp.rating_avg, vp.rating_count, vp.verification_status = 'approved',
         l.status, l.created_at, l.expires_at
  from labelled l join vendor_profiles vp on vp.user_id = l.vendor_id
  where (l.status = 'pending' and l.expires_at > now()) or l.status = 'accepted'
  order by (l.status = 'accepted') desc, l.price asc;
end $$;

-- ---------------------------------------------------------------------
-- Vendor feed & bidding
-- ---------------------------------------------------------------------
-- Open requests that match the vendor's categories/brands/area.
-- Deliberately returns NO customer identity, phone or address.
create or replace function public.vendor_feed()
returns table (request_id uuid, part_name text, category text, vehicle text,
               requested_condition public.part_condition, urgency public.urgency_level,
               area text, created_at timestamptz, expires_at timestamptz,
               bid_count int, my_bid_id uuid)
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_vp vendor_profiles;
begin
  select * into v_vp from vendor_profiles where user_id = v_uid;
  if not found then return; end if;
  return query
  select r.id, r.part_name, pc.name, format('%s %s %s', v.year, mk.name, md.name),
         r.requested_condition, r.urgency, coalesce(r.broadcast_city, 'Nationwide'),
         r.created_at, r.expires_at,
         (select count(*)::int from bids b where b.request_id = r.id and b.status = 'pending' and b.expires_at > now()),
         (select b.id from bids b where b.request_id = r.id and b.vendor_id = v_uid)
  from part_requests r
  join vehicles v on v.id = r.vehicle_id
  join vehicle_makes mk on mk.id = v.make_id
  join vehicle_models md on md.id = v.model_id
  join part_categories pc on pc.id = r.category_id
  where r.status = 'open' and r.expires_at > now() and r.customer_id <> v_uid
    and exists (select 1 from vendor_categories vc where vc.vendor_id = v_uid and vc.category_id = r.category_id)
    and (not exists (select 1 from vendor_brands vb where vb.vendor_id = v_uid)
         or exists (select 1 from vendor_brands vb where vb.vendor_id = v_uid and vb.make_id = v.make_id))
    and (r.broadcast_city is null or r.broadcast_city = v_vp.city or v_vp.delivery_radius <> 'local')
  order by (r.urgency = 'urgent') desc, r.created_at desc;
end $$;

create or replace function public.place_bid(
  p_request uuid, p_price numeric, p_condition public.part_condition, p_availability text,
  p_delivery_time text, p_warranty_months int, p_return_policy text, p_note text)
returns public.bids language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_req part_requests; v_bid bids;
        v_cost int := (_settings()).vendor_bid_cost; v_wallet uuid;
begin
  if not coalesce((select is_live from vendor_profiles where user_id = v_uid), false) then
    raise exception 'VENDOR_NOT_LIVE: your store must be verified before you can bid';
  end if;
  if p_price is null or p_price <= 0 then raise exception 'INVALID_INPUT: price must be greater than 0'; end if;

  select * into v_req from part_requests where id = p_request for update;
  if not found or v_req.status <> 'open' or v_req.expires_at <= now() then raise exception 'REQUEST_CLOSED'; end if;
  if v_req.customer_id = v_uid then raise exception 'NOT_ALLOWED: cannot bid on your own request'; end if;
  if exists (select 1 from bids where request_id = p_request and vendor_id = v_uid) then
    raise exception 'ALREADY_BID';
  end if;

  insert into bids (request_id, vendor_id, price, condition, availability, delivery_time,
                    warranty_months, return_policy, note, tokens_spent, expires_at)
  values (p_request, v_uid, round(p_price, 2), p_condition, p_availability, p_delivery_time,
          coalesce(p_warranty_months, 0), p_return_policy, p_note, v_cost,
          now() + (_settings()).bid_ttl)
  returning * into v_bid;

  v_wallet := _wallet_id(v_uid, 'vendor');
  perform _wallet_spend(v_wallet, v_cost, 'bid_spend', v_bid.id, null,
                        format('Bid on %s', v_req.part_name));

  perform _notify(v_req.customer_id, 'customer', 'new_bid', 'New bid received',
                  format('A verified vendor sent a quote for %s.', v_req.part_name),
                  jsonb_build_object('request_id', v_req.id));
  return v_bid;
end $$;

create or replace function public.my_bids()
returns table (bid_id uuid, request_id uuid, part_name text, vehicle text, price numeric, currency text,
               status public.bid_status, created_at timestamptz, expires_at timestamptz, match_id uuid)
language sql stable security definer set search_path = public as $$
  select b.id, r.id, r.part_name, format('%s %s %s', v.year, mk.name, md.name), b.price, b.currency,
         case when b.status = 'pending' and (b.expires_at <= now() or r.expires_at <= now())
              then 'expired'::bid_status else b.status end,
         b.created_at, b.expires_at, m.id
  from bids b
  join part_requests r on r.id = b.request_id
  join vehicles v on v.id = r.vehicle_id
  join vehicle_makes mk on mk.id = v.make_id
  join vehicle_models md on md.id = v.model_id
  left join matches m on m.bid_id = b.id
  where b.vendor_id = auth.uid()
    and (b.status = 'accepted' or (b.status = 'pending' and b.expires_at > now() and r.expires_at > now()))
  order by b.created_at desc;
$$;

-- ---------------------------------------------------------------------
-- Accepting a bid (single transaction)
-- ---------------------------------------------------------------------
create or replace function public.accept_bid(p_bid uuid)
returns public.matches language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('customer'); v_bid bids; v_req part_requests; v_match matches;
        v_cost int := (_settings()).customer_accept_cost;
begin
  select * into v_bid from bids where id = p_bid for update;
  if not found then raise exception 'BID_CLOSED'; end if;
  select * into v_req from part_requests where id = v_bid.request_id for update;
  if v_req.customer_id <> v_uid then raise exception 'NOT_ALLOWED'; end if;
  if v_req.status <> 'open' or v_req.expires_at <= now() then raise exception 'REQUEST_CLOSED'; end if;
  if v_bid.status <> 'pending' or v_bid.expires_at <= now() then raise exception 'BID_CLOSED'; end if;

  insert into matches (request_id, bid_id, customer_id, vendor_id, agreed_price)
  values (v_req.id, v_bid.id, v_uid, v_bid.vendor_id, v_bid.price) returning * into v_match;

  perform _wallet_spend(_wallet_id(v_uid, 'customer'), v_cost, 'accept_spend', v_bid.id, v_match.id,
                        format('Accepted quote for %s', v_req.part_name));

  update bids set status = 'accepted', decided_at = now() where id = v_bid.id;
  update part_requests set status = 'matched', matched_at = now() where id = v_req.id;

  perform _notify(v_bid.vendor_id, 'vendor', 'bid_accepted', 'Your bid was accepted!',
                  format('The customer accepted your quote for %s. You can now contact them.', v_req.part_name),
                  jsonb_build_object('match_id', v_match.id));

  insert into notifications (user_id, role, type, title, body, data)
  select b.vendor_id, 'vendor', 'bid_rejected', 'Request closed',
         format('The customer chose another quote for %s.', v_req.part_name),
         jsonb_build_object('request_id', v_req.id)
  from bids b where b.request_id = v_req.id and b.status = 'pending' and b.id <> v_bid.id;
  update bids set status = 'rejected', decided_at = now()
  where request_id = v_req.id and status = 'pending' and id <> v_bid.id;

  return v_match;
end $$;

-- Contact details are only released to the two sides of a match.
create or replace function public.get_match_contact(p_match uuid)
returns table (role public.app_role, display_name text, phone text, whatsapp text,
               city text, address text, verified boolean, part_name text, agreed_price numeric)
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _uid(); m matches;
begin
  select * into m from matches where id = p_match;
  if not found or v_uid not in (m.customer_id, m.vendor_id) then raise exception 'NOT_ALLOWED'; end if;

  if v_uid = m.customer_id then          -- customer sees the vendor
    return query
    select 'vendor'::app_role, vp.business_name, p.phone, vp.whatsapp, vp.city, vp.shop_address,
           vp.verification_status = 'approved', r.part_name, m.agreed_price
    from vendor_profiles vp join profiles p on p.id = vp.user_id
    join part_requests r on r.id = m.request_id
    where vp.user_id = m.vendor_id;
  else                                     -- vendor sees the customer
    return query
    select 'customer'::app_role, p.full_name, p.phone, p.phone, p.city, p.address,
           true, r.part_name, m.agreed_price
    from profiles p join part_requests r on r.id = m.request_id
    where p.id = m.customer_id;
  end if;
end $$;

create or replace function public.complete_match(p_match uuid, p_rating int, p_comment text)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _uid(); m matches; v_other uuid;
begin
  select * into m from matches where id = p_match;
  if not found or v_uid not in (m.customer_id, m.vendor_id) then raise exception 'NOT_ALLOWED'; end if;
  v_other := case when v_uid = m.customer_id then m.vendor_id else m.customer_id end;
  insert into reviews (match_id, reviewer_id, reviewee_id, rating, comment)
  values (p_match, v_uid, v_other, p_rating, p_comment)
  on conflict (match_id, reviewer_id) do update set rating = excluded.rating, comment = excluded.comment;
  if v_uid = m.customer_id then
    update matches set status = 'completed', completed_at = coalesce(completed_at, now()) where id = p_match;
    update vendor_profiles vp set
      rating_avg = (select round(avg(rating)::numeric, 2) from reviews where reviewee_id = vp.user_id),
      rating_count = (select count(*) from reviews where reviewee_id = vp.user_id)
    where vp.user_id = m.vendor_id;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Wallet & purchases
-- ---------------------------------------------------------------------
create or replace function public.my_wallet(p_role public.app_role)
returns table (wallet_id uuid, balance int, expiring_soon int, next_expiry timestamptz)
language sql stable security definer set search_path = public as $$
  select w.id, _available_tokens(w.id),
         (select coalesce(sum(remaining), 0)::int from token_lots
           where wallet_id = w.id and remaining > 0 and expires_at > now() and expires_at <= now() + interval '7 days'),
         (select min(expires_at) from token_lots where wallet_id = w.id and remaining > 0 and expires_at > now())
  from wallets w where w.user_id = auth.uid() and w.role = p_role;
$$;

-- Called ONLY by the verify-play-purchase Edge Function (service_role) after
-- Google confirmed the receipt. Idempotent on purchase_token.
create or replace function public.credit_play_purchase(
  p_user uuid, p_role public.app_role, p_product text, p_purchase_token text,
  p_order_id text, p_price_micros bigint, p_currency text, p_raw jsonb)
returns int language plpgsql security definer set search_path = public as $$
declare v_pkg token_packages; v_wallet uuid; v_pay uuid; v_bal int;
begin
  if coalesce(auth.role(), '') <> 'service_role' and current_user not in ('postgres', 'service_role') then
    raise exception 'NOT_ALLOWED';
  end if;
  select * into v_pkg from token_packages where product_id = p_product and active;
  if not found then raise exception 'INVALID_INPUT: unknown product %', p_product; end if;
  v_wallet := _wallet_id(p_user, p_role);
  if v_wallet is null then raise exception 'ROLE_REQUIRED: %', p_role; end if;

  insert into payments (user_id, wallet_id, product_id, purchase_token, order_id, tokens,
                        price_micros, price_currency, status, raw_response, verified_at)
  values (p_user, v_wallet, p_product, p_purchase_token, p_order_id, v_pkg.tokens,
          p_price_micros, p_currency, 'verified', p_raw, now())
  on conflict (purchase_token) do nothing
  returning id into v_pay;

  if v_pay is null then            -- already credited earlier
    return _available_tokens(v_wallet);
  end if;
  v_bal := _wallet_credit(v_wallet, v_pkg.tokens, 'purchase', v_pay, v_pkg.label);
  perform _notify(p_user, p_role, 'tokens_credited', 'Tokens added',
                  format('%s tokens were added to your wallet.', v_pkg.tokens));
  return v_bal;
end $$;

-- ---------------------------------------------------------------------
-- Notifications / devices
-- ---------------------------------------------------------------------
create or replace function public.mark_notifications_read(p_ids uuid[] default null) returns void
language sql security definer set search_path = public as $$
  update notifications set is_read = true
  where user_id = auth.uid() and (p_ids is null or id = any(p_ids));
$$;

create or replace function public.register_device(p_token text, p_platform text default 'android') returns void
language sql security definer set search_path = public as $$
  insert into device_tokens (token, user_id, platform, updated_at)
  values (p_token, public._uid(), coalesce(p_platform, 'android'), now())
  on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
$$;

-- ---------------------------------------------------------------------
-- Scheduled job: run every 10 minutes (pg_cron, see 0004)
--   * pending bids older than 3 days -> expired (hidden from both sides)
--   * open requests older than 3 days -> expired, their pending bids expired
--   * token lots older than 60 days -> expired, ledger entry written
-- ---------------------------------------------------------------------
create or replace function public.expire_stale() returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_bids int; v_reqs int; v_lots int := 0; w_row record; v_bal int;
begin
  with x as (
    update part_requests set status = 'expired'
    where status = 'open' and expires_at <= now()
    returning id, customer_id, part_name
  ), n as (
    insert into notifications (user_id, role, type, title, body, data)
    select customer_id, 'customer', 'request_expired', 'Request expired',
           format('Your request for %s expired without an accepted bid. Post it again any time.', part_name),
           jsonb_build_object('request_id', id)
    from x returning 1
  ) select count(*) into v_reqs from x;

  with y as (
    update bids b set status = 'expired', decided_at = now()
    where b.status = 'pending'
      and (b.expires_at <= now()
           or exists (select 1 from part_requests pr where pr.id = b.request_id and pr.status <> 'open'))
    returning b.id
  ) select count(*) into v_bids from y;

  for w_row in
    select l.wallet_id, sum(l.remaining)::int as amt, w.user_id, w.role
    from token_lots l join wallets w on w.id = l.wallet_id
    where l.remaining > 0 and l.expires_at <= now()
    group by l.wallet_id, w.user_id, w.role
  loop
    perform 1 from wallets where id = w_row.wallet_id for update;
    update token_lots set remaining = 0 where wallet_id = w_row.wallet_id and remaining > 0 and expires_at <= now();
    v_bal := _available_tokens(w_row.wallet_id);
    update wallets set balance = v_bal where id = w_row.wallet_id;
    insert into wallet_transactions (wallet_id, type, amount, balance_after, note)
    values (w_row.wallet_id, 'expiry', -w_row.amt, v_bal, 'Unused tokens expired after 60 days');
    perform _notify(w_row.user_id, w_row.role, 'tokens_expired', 'Tokens expired',
                    format('%s unused tokens expired after 60 days.', w_row.amt));
    v_lots := v_lots + 1;
  end loop;

  return jsonb_build_object('requests_expired', v_reqs, 'bids_expired', v_bids, 'wallets_expired', v_lots);
end $$;
