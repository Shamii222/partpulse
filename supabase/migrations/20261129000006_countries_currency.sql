-- =====================================================================
-- PartPulse — 0006 Countries & currencies
-- * countries table (dial code + currency per country)
-- * profiles.country_code; phone/WhatsApp validated per country
-- * requests carry the customer's country; vendors see their own country
--   (or every country if their delivery radius is "international")
-- * bids and matches are priced in the VENDOR's local currency
-- Token prices are not stored here: Google Play shows each buyer the price
-- in their own Play-country currency (set per country in Play Console).
-- =====================================================================

create table public.countries (
  code            text primary key,          -- ISO 3166-1 alpha-2
  name            text not null,
  dial_code       text not null,             -- digits only, e.g. 92
  currency        text not null,             -- ISO 4217, e.g. PKR
  currency_symbol text not null,
  active          boolean not null default true
);
alter table public.countries enable row level security;
create policy read_countries on public.countries for select to authenticated using (active);
revoke insert, update, delete on public.countries from anon, authenticated;

insert into public.countries (code, name, dial_code, currency, currency_symbol) values
  ('PK', 'Pakistan', '92', 'PKR', 'Rs'),
  ('AE', 'United Arab Emirates', '971', 'AED', 'AED'),
  ('SA', 'Saudi Arabia', '966', 'SAR', 'SAR'),
  ('QA', 'Qatar', '974', 'QAR', 'QAR'),
  ('OM', 'Oman', '968', 'OMR', 'OMR'),
  ('KW', 'Kuwait', '965', 'KWD', 'KWD'),
  ('BH', 'Bahrain', '973', 'BHD', 'BHD'),
  ('GB', 'United Kingdom', '44', 'GBP', '£'),
  ('US', 'United States', '1', 'USD', '$'),
  ('CA', 'Canada', '1', 'CAD', 'C$'),
  ('NG', 'Nigeria', '234', 'NGN', '₦')
on conflict (code) do nothing;

alter table public.profiles add column country_code text not null default 'PK' references public.countries(code);
alter table public.profiles drop constraint phone_format;
alter table public.profiles add constraint phone_format check (phone is null or phone ~ '^\+[1-9][0-9]{7,14}$');

alter table public.vendor_profiles drop constraint if exists vendor_profiles_whatsapp_check;
alter table public.vendor_profiles add constraint vendor_profiles_whatsapp_check
  check (whatsapp is null or whatsapp ~ '^\+[1-9][0-9]{7,14}$');

alter table public.part_requests add column country_code text not null default 'PK' references public.countries(code);
alter table public.matches add column currency text not null default 'PKR';
create index on public.part_requests (country_code) where status = 'open';

-- Country-aware phone normaliser. Pakistan keeps the strict mobile rule.
create or replace function public._normalize_phone(p text, p_country text) returns text
language plpgsql stable set search_path = public as $$
declare d text := regexp_replace(coalesce(p, ''), '[^0-9]', '', 'g'); v_dial text;
begin
  if d = '' then return null; end if;
  select dial_code into v_dial from countries where code = p_country;
  if v_dial is null then raise exception 'INVALID_INPUT: unknown country %', p_country; end if;
  if d like '00%' then d := substr(d, 3); end if;
  if d like v_dial || '%' and length(d) > length(v_dial) + 6 then d := substr(d, length(v_dial) + 1);
  elsif d like '0%' then d := substr(d, 2);
  end if;
  if p_country = 'PK' and d !~ '^3[0-9]{9}$' then
    raise exception 'INVALID_INPUT: phone must be a Pakistani mobile number';
  end if;
  if length(d) < 6 or length(d) > 12 then raise exception 'INVALID_INPUT: phone number is not valid'; end if;
  return '+' || v_dial || d;
end $$;

create or replace function public._currency_of(p_user uuid) returns text
language sql stable security definer set search_path = public as $$
  select c.currency from profiles p join countries c on c.code = p.country_code where p.id = p_user;
$$;

drop function public.update_my_profile(text, text, text, text);
create or replace function public.update_my_profile(p_full_name text, p_phone text, p_city text, p_address text,
                                                    p_country text default 'PK')
returns public.profiles language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _uid(); v_old profiles; v_new profiles; v_phone text; v_locked boolean;
        v_country text := upper(coalesce(nullif(trim(p_country), ''), 'PK'));
begin
  select * into v_old from profiles where id = v_uid for update;
  if not found then raise exception 'NOT_AUTHENTICATED'; end if;

  if coalesce(trim(p_full_name), '') = '' or coalesce(trim(p_city), '') = '' or coalesce(trim(p_address), '') = '' then
    raise exception 'INVALID_INPUT: name, phone, city and address are required';
  end if;
  if v_country is distinct from v_old.country_code and exists (
       select 1 from vendor_profiles where user_id = v_uid
         and verification_status in ('pending_review', 'approved', 'suspended')) then
    raise exception 'FIELD_LOCKED: country, phone and address cannot be changed after store verification. Contact support.';
  end if;
  v_phone := _normalize_phone(p_phone, v_country);
  if v_phone is null then raise exception 'INVALID_INPUT: name, phone, city and address are required'; end if;

  select exists (select 1 from vendor_profiles
                 where user_id = v_uid and verification_status in ('pending_review', 'approved', 'suspended'))
    into v_locked;
  if v_locked and (v_phone is distinct from v_old.phone or trim(p_address) is distinct from v_old.address
                   or v_country is distinct from v_old.country_code) then
    raise exception 'FIELD_LOCKED: country, phone and address cannot be changed after store verification. Contact support.';
  end if;

  update profiles set full_name = trim(p_full_name), phone = v_phone, country_code = v_country,
                      city = trim(p_city), address = trim(p_address)
  where id = v_uid returning * into v_new;
  return v_new;
exception when unique_violation then
  raise exception 'INVALID_INPUT: this phone number is already used by another account';
end $$;

create or replace function public.save_vendor_profile(
  p_business_name text, p_business_type text, p_established_year int, p_whatsapp text,
  p_market text, p_city text, p_shop_address text, p_delivery_radius public.delivery_radius,
  p_delivery_time text, p_inventory_size text, p_conditions public.part_condition[],
  p_categories text[], p_brands text[])
returns public.vendor_profiles language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_old vendor_profiles; v_new vendor_profiles;
        v_whatsapp text := _normalize_phone(p_whatsapp, (select country_code from profiles where id = auth.uid())); v_market int; v_locked boolean := false;
begin
  if coalesce(trim(p_business_name), '') = '' or v_whatsapp is null
     or coalesce(trim(p_shop_address), '') = '' or coalesce(trim(p_city), '') = '' then
    raise exception 'INVALID_INPUT: business name, WhatsApp, city and shop address are required';
  end if;
  if coalesce(array_length(p_categories, 1), 0) = 0 then
    raise exception 'INVALID_INPUT: pick at least one part category';
  end if;

  if coalesce(trim(p_market), '') <> '' then
    insert into markets (name, city, country) values (trim(p_market), trim(p_city), (select country_code from profiles where id = v_uid))
      on conflict (name, city) do nothing;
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

create or replace function public.create_request(
  p_make text, p_model text, p_year int, p_trim text, p_engine text,
  p_category text, p_part_name text, p_description text,
  p_condition public.part_condition, p_urgency public.urgency_level, p_broadcast_city text)
returns public.part_requests language plpgsql security definer set search_path = public as $$
declare v_uid uuid := _require_role('customer'); v_make int; v_model int; v_cat int; v_vehicle uuid;
        v_req part_requests; v_city text := nullif(trim(coalesce(p_broadcast_city, '')), '');
        v_country text := (select country_code from profiles where id = auth.uid());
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
                             requested_condition, urgency, broadcast_city, country_code, expires_at)
  values (v_uid, v_vehicle, v_cat, trim(p_part_name), p_description,
          coalesce(p_condition, 'any'), coalesce(p_urgency, 'normal'), v_city, v_country,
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
    and ((select country_code from profiles where id = vp.user_id) = v_country or vp.delivery_radius = 'international')
    and (v_city is null or vp.city = v_city or vp.delivery_radius <> 'local');

  return v_req;
end $$;

create or replace function public.vendor_feed()
returns table (request_id uuid, part_name text, category text, vehicle text,
               requested_condition public.part_condition, urgency public.urgency_level,
               area text, created_at timestamptz, expires_at timestamptz,
               bid_count int, my_bid_id uuid)
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_vp vendor_profiles;
        v_country text := (select country_code from profiles where id = auth.uid());
begin
  select * into v_vp from vendor_profiles where user_id = v_uid;
  if not found then return; end if;
  return query
  select r.id, r.part_name, pc.name, format('%s %s %s', v.year, mk.name, md.name),
         r.requested_condition, r.urgency,
         case when r.country_code = v_country then coalesce(r.broadcast_city, 'Nationwide')
              else coalesce(r.broadcast_city || ', ', '') || r.country_code end,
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
    and (r.country_code = v_country or v_vp.delivery_radius = 'international')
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

  insert into bids (request_id, vendor_id, price, currency, condition, availability, delivery_time,
                    warranty_months, return_policy, note, tokens_spent, expires_at)
  values (p_request, v_uid, round(p_price, 2), coalesce(_currency_of(v_uid), 'PKR'), p_condition, p_availability, p_delivery_time,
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

  insert into matches (request_id, bid_id, customer_id, vendor_id, agreed_price, currency)
  values (v_req.id, v_bid.id, v_uid, v_bid.vendor_id, v_bid.price, v_bid.currency) returning * into v_match;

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

drop function public.get_match_contact(uuid);
create or replace function public.get_match_contact(p_match uuid)
returns table (role public.app_role, display_name text, phone text, whatsapp text,
               city text, address text, verified boolean, part_name text, agreed_price numeric,
               currency text, country_code text)
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _uid(); m matches;
begin
  select * into m from matches where id = p_match;
  if not found or v_uid not in (m.customer_id, m.vendor_id) then raise exception 'NOT_ALLOWED'; end if;

  if v_uid = m.customer_id then          -- customer sees the vendor
    return query
    select 'vendor'::app_role, vp.business_name, p.phone, vp.whatsapp, vp.city, vp.shop_address,
           vp.verification_status = 'approved', r.part_name, m.agreed_price, m.currency, p.country_code
    from vendor_profiles vp join profiles p on p.id = vp.user_id
    join part_requests r on r.id = m.request_id
    where vp.user_id = m.vendor_id;
  else                                     -- vendor sees the customer
    return query
    select 'customer'::app_role, p.full_name, p.phone, p.phone, p.city, p.address,
           true, r.part_name, m.agreed_price, m.currency, p.country_code
    from profiles p join part_requests r on r.id = m.request_id
    where p.id = m.customer_id;
  end if;
end $$;

revoke execute on function public._currency_of(uuid) from public, anon, authenticated;
