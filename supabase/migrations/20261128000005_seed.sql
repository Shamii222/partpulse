-- =====================================================================
-- PartPulse — 0005 Reference data (safe to re-run)
-- =====================================================================

insert into public.part_categories (name) values
  ('Brake System'), ('Engine Parts'), ('Cooling'), ('Electrical'), ('Body & Glass'), ('Exhaust'),
  ('Suspension'), ('Fuel System'), ('ECU / Sensors'), ('Transmission'), ('Lighting'), ('Interior')
on conflict (name) do nothing;

insert into public.vehicle_makes (name) values
  ('Toyota'), ('Honda'), ('Suzuki'), ('Hyundai'), ('Kia'), ('Changan'), ('MG'), ('Nissan'),
  ('Daihatsu'), ('Mitsubishi'), ('BMW'), ('Mercedes'), ('Audi'), ('Proton'), ('Haval'), ('Ford')
on conflict (name) do nothing;

-- City-level markets. Vendors can also type their own market name;
-- save_vendor_profile() adds it here automatically.
insert into public.markets (name, city) values
  ('Main auto market', 'Karachi'), ('Main auto market', 'Lahore'), ('Main auto market', 'Islamabad'),
  ('Main auto market', 'Rawalpindi'), ('Main auto market', 'Faisalabad'), ('Main auto market', 'Multan'),
  ('Main auto market', 'Peshawar'), ('Main auto market', 'Quetta'), ('Main auto market', 'Hyderabad'),
  ('Main auto market', 'Gujranwala'), ('Main auto market', 'Sialkot')
on conflict (name, city) do nothing;

-- Token packs. product_id MUST match the in-app products you create in
-- Google Play Console (Monetize > Products > In-app products, type: consumable).
insert into public.token_packages (product_id, tokens, label, price_hint, sort_order) values
  ('tokens_50',  50,  '50 tokens',  null, 1),
  ('tokens_150', 150, '150 tokens', null, 2),
  ('tokens_500', 500, '500 tokens', null, 3)
on conflict (product_id) do nothing;
