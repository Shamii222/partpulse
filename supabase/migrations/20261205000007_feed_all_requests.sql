-- PartPulse 0007: vendors see EVERY open customer request in their country
-- (all countries for "international" stores), not only the ones that match
-- their categories / brands / city. Requests that don't fit come back with a
-- `match_note` (e.g. "Your store doesn't sell Cooling parts"); the app shows it
-- and asks before bidding. place_bid is unchanged: a vendor may still bid on a
-- non-matching request, and must still be verified (is_live) to bid.

drop function if exists public.vendor_feed();

create or replace function public.vendor_feed()
returns table (request_id uuid, part_name text, category text, vehicle text,
               requested_condition public.part_condition, urgency public.urgency_level,
               area text, created_at timestamptz, expires_at timestamptz,
               bid_count int, my_bid_id uuid, match_note text)
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := _require_role('vendor'); v_vp vendor_profiles;
        v_country text := (select country_code from profiles where id = auth.uid());
begin
  select * into v_vp from vendor_profiles where user_id = v_uid;
  if not found then return; end if;
  return query
  select q.request_id, q.part_name, q.category, q.vehicle, q.requested_condition, q.urgency,
         q.area, q.created_at, q.expires_at, q.bid_count, q.my_bid_id, q.match_note
  from (
    select r.id as request_id, r.part_name, pc.name as category,
           format('%s %s %s', v.year, mk.name, md.name) as vehicle,
           r.requested_condition, r.urgency,
           case when r.country_code = v_country then coalesce(r.broadcast_city, 'Nationwide')
                else coalesce(r.broadcast_city || ', ', '') || r.country_code end as area,
           r.created_at, r.expires_at,
           (select count(*)::int from bids b
             where b.request_id = r.id and b.status = 'pending' and b.expires_at > now()) as bid_count,
           (select b.id from bids b where b.request_id = r.id and b.vendor_id = v_uid) as my_bid_id,
           case
             when not exists (select 1 from vendor_categories vc
                              where vc.vendor_id = v_uid and vc.category_id = r.category_id)
               then format('Your store doesn''t sell %s parts', pc.name)
             when exists (select 1 from vendor_brands vb where vb.vendor_id = v_uid)
              and not exists (select 1 from vendor_brands vb where vb.vendor_id = v_uid and vb.make_id = v.make_id)
               then format('Your store doesn''t list %s', mk.name)
             when r.broadcast_city is not null and r.broadcast_city <> v_vp.city
              and v_vp.delivery_radius = 'local'
               then format('Outside your delivery area (%s)', r.broadcast_city)
             else null
           end as match_note
    from part_requests r
    join vehicles v on v.id = r.vehicle_id
    join vehicle_makes mk on mk.id = v.make_id
    join vehicle_models md on md.id = v.model_id
    join part_categories pc on pc.id = r.category_id
    where r.status = 'open' and r.expires_at > now() and r.customer_id <> v_uid
      and (r.country_code = v_country or v_vp.delivery_radius = 'international')
  ) q
  order by (q.match_note is null) desc, (q.urgency = 'urgent') desc, q.created_at desc;
end $$;

revoke execute on function public.vendor_feed() from public, anon;
grant execute on function public.vendor_feed() to authenticated;
