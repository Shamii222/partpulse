\set ON_ERROR_STOP 0
\pset footer off
-- users: C = customer, V1/V2/V3 = vendors, A = admin
insert into auth.users (id, email, raw_user_meta_data) values
 ('00000000-0000-0000-0000-00000000000c','cust@gmail.com','{"full_name":"Ali Customer"}'),
 ('00000000-0000-0000-0000-0000000000a1','v1@gmail.com','{"full_name":"Vendor One"}'),
 ('00000000-0000-0000-0000-0000000000a2','v2@gmail.com','{}'),
 ('00000000-0000-0000-0000-0000000000a3','v3@gmail.com','{}'),
 ('00000000-0000-0000-0000-0000000000ad','admin@gmail.com','{}');
insert into user_roles values ('00000000-0000-0000-0000-0000000000ad','admin');

\echo '--- T1 profile incomplete -> cannot activate role'
set role authenticated; set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select activate_role('customer');
\echo '--- T2 complete profile (phone normalised), get 50 tokens'
select phone, is_complete from update_my_profile('Ali Khan','0300-1234567','Karachi','House 1, Block 2, Gulshan');
select balance from activate_role('customer');
select type, amount, balance_after from wallet_transactions;
\echo '--- T3 direct table write is blocked'
update profiles set email='hacker@x.com';
insert into wallets(user_id, role, balance) values (auth.uid(),'vendor',9999);
\echo '--- T4 customer posts a request'
select part_name, status, expires_at - created_at as ttl from create_request('Toyota','Corolla',2018,null,'1.8L','Brake System','Front Brake Pads','OEM please','new','urgent','Karachi');

-- vendors
\echo '--- T5 vendor 1 sets up store, uploads doc -> pending, cannot bid yet'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select phone from update_my_profile('Vendor One','+923211111111','Karachi','Shop 5 Main Market');
select balance from activate_role('vendor');
select verification_status, is_live from save_vendor_profile('AutoPlus','Retail Shop',2015,'03211111111','Main auto market','Karachi','Shop 5 Main Market','nationwide','1-2 days','Medium','{new,used}','{"Brake System","Engine Parts"}','{Toyota,Honda}');
select status from submit_vendor_document('fbr_ntn','00000000-0000-0000-0000-0000000000a1/ntn.pdf','ntn.pdf');
select part_name, vehicle, area from vendor_feed();
select place_bid((select request_id from vendor_feed() limit 1), 9000,'new','In Stock','Same day',6,'7 days',null);
\echo '--- T6 vendor cannot upload doc into someone else folder'
select submit_vendor_document('noc','00000000-0000-0000-0000-0000000000a2/x.pdf','x.pdf');
\echo '--- T7 vendor cannot see the customer request row directly'
select count(*) as direct_rows from part_requests;

\echo '--- T8 admin approves -> live'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ad';
select admin_review_document((select id from vendor_documents limit 1), true);
reset role;
select business_name, verification_status, is_live from vendor_profiles;

-- vendor 2 & 3 quickly
set role authenticated; set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select 1 from update_my_profile('Vendor Two','03332222222','Karachi','Shop 9');
select 1 from activate_role('vendor');
select 1 from save_vendor_profile('BrakeHub','Workshop',2010,'03332222222','Main auto market','Karachi','Shop 9','local','Same day','Small','{new}','{"Brake System"}','{}');
select 1 from submit_vendor_document('noc','00000000-0000-0000-0000-0000000000a2/noc.jpg','noc.jpg');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a3';
select 1 from update_my_profile('Vendor Three','03453333333','Lahore','Shop 3');
select 1 from activate_role('vendor');
select 1 from save_vendor_profile('LahoreParts','Importer',2000,'03453333333','Main auto market','Lahore','Shop 3','local','3-5 days','Large','{used}','{"Brake System"}','{Toyota}');
select 1 from submit_vendor_document('secp_incorporation','00000000-0000-0000-0000-0000000000a3/secp.pdf','secp.pdf');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ad';
select admin_review_document(id, true) from vendor_documents where status='pending';

\echo '--- T9 matching: V3 is local in Lahore, request is Karachi -> V3 sees nothing'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a3';
select count(*) as v3_feed from vendor_feed();

\echo '--- T10 V1 & V2 bid (25 tokens each); duplicate bid blocked'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select price, tokens_spent, expires_at - created_at as bid_ttl from place_bid((select request_id from vendor_feed() limit 1), 9000,'new','In Stock','Same day',6,'7 days',null);
select balance from my_wallet('vendor');
select place_bid((select request_id from vendor_feed() limit 1), 8000,'new','In Stock','Same day',6,'7 days',null);
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select price from place_bid((select request_id from vendor_feed() limit 1), 8500,'new','Ready in hours','Same day',3,'No return',null);
\echo '--- T11 V2 bids again on a 2nd request -> balance 0 -> 3rd bid blocked (INSUFFICIENT_TOKENS)'
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select 1 from create_request('Honda','Civic',2020,null,null,'Brake System','Rear discs',null,'any','normal',null);
select 1 from create_request('Honda','City',2019,null,null,'Brake System','Brake shoes',null,'any','normal',null);
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select price from place_bid((select request_id from vendor_feed() where part_name='Rear discs'), 5000,'new','In Stock',null,0,null,null);
select balance from my_wallet('vendor');
select place_bid((select request_id from vendor_feed() where part_name='Brake shoes'), 3000,'new','In Stock',null,0,null,null);

\echo '--- T12 customer: notifications + anonymous bids (no vendor name/phone/address)'
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select type, title, body from notifications order by created_at;
select vendor_label, price, warranty_months, return_policy, vendor_verified from get_request_bids((select id from my_requests() where part_name='Front Brake Pads'));
select count(*) as customer_can_read_bids_table from bids;
\echo '--- T13 contact not available before accept, customer cannot see vendor_profiles'
select count(*) from vendor_profiles;
\echo '--- T14 accept cheapest bid -> match, others rejected, 5 tokens spent'
select agreed_price from accept_bid((select bid_id from get_request_bids((select id from my_requests() where part_name='Front Brake Pads')) order by price limit 1));
select balance from my_wallet('customer');
select part_name, status, active_bids, match_id is not null as matched from my_requests();
select role, display_name, whatsapp, address, verified from get_match_contact((select id from matches limit 1));
\echo '--- T15 vendor side after accept'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select part_name, status from my_bids();
select type, title from notifications order by created_at desc limit 2;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select role, display_name, phone, address from get_match_contact((select id from matches limit 1));
select part_name, status from my_bids();
\echo '--- T16 vendor 1 cannot change WhatsApp / address after verification'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select save_vendor_profile('AutoPlus','Retail Shop',2015,'03219999999','Main auto market','Karachi','Shop 5 Main Market','nationwide','1-2 days','Medium','{new}','{"Brake System"}','{Toyota}');
select update_my_profile('Vendor One','+923211111111','Karachi','New address');
select delivery_time from save_vendor_profile('AutoPlus','Retail Shop',2015,'03211111111','Main auto market','Karachi','Shop 5 Main Market','nationwide','Same day','Medium','{new}','{"Brake System"}','{Toyota}');
\echo '--- T17 3-day expiry + 60-day token expiry (time travel as admin)'
reset role;
update bids set expires_at = now() - interval '1 minute' where status='pending';
update part_requests set expires_at = now() - interval '1 minute' where status='open' and part_name='Brake shoes';
update token_lots set expires_at = now() - interval '1 minute' where wallet_id = (select id from wallets where user_id='00000000-0000-0000-0000-0000000000a3' and role='vendor');
select expire_stale();
select part_name, status from part_requests order by created_at;
select w.role, w.balance, (select string_agg(type||':'||amount, ', ' order by created_at) from wallet_transactions t where t.wallet_id=w.id) from wallets w join profiles p on p.id=w.user_id order by p.full_name;
set role authenticated; set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select part_name, status from my_requests();
\echo '--- T18 Play purchase credit: blocked for clients, idempotent for service_role'
select credit_play_purchase('00000000-0000-0000-0000-0000000000a3','vendor','tokens_150','tok-1','GPA.1',1,'PKR','{}');
reset role; set role service_role; set request.jwt.claim.role='service_role';
select credit_play_purchase('00000000-0000-0000-0000-0000000000a3','vendor','tokens_150','tok-1','GPA.1',1,'PKR','{}') as bal1;
select credit_play_purchase('00000000-0000-0000-0000-0000000000a3','vendor','tokens_150','tok-1','GPA.1',1,'PKR','{}') as bal_replay;
reset role;
\echo '--- T19 public store directory has no phone/whatsapp/address'
set role authenticated; set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select * from public_stores order by business_name;
\echo '--- T20 duplicate phone on another account rejected'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ad';
select update_my_profile('Admin','03001234567','Karachi','x');

\echo '=== COUNTRIES & CURRENCY ==='
reset role;
insert into auth.users (id, email) values
 ('00000000-0000-0000-0000-0000000000e1','ae.cust@gmail.com'),
 ('00000000-0000-0000-0000-0000000000e2','ae.vendor@gmail.com');
set role authenticated;
\echo '--- T21 UAE customer: +971 number normalised, request tagged AE'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select phone, country_code from update_my_profile('Omar','050 123 4567','Dubai','Villa 3, Al Barsha','AE');
select 1 from activate_role('customer');
select part_name, country_code from create_request('Toyota','Land Cruiser',2022,null,null,'Brake System','Brake discs',null,'any','normal',null);
\echo '--- T22 PK vendor (nationwide, not international) must NOT see the UAE request'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select count(*) as pk_vendor_sees_ae from vendor_feed() where part_name = 'Brake discs';
\echo '--- T23 UAE vendor bids -> price in AED; customer sees AED; match + contact in AED'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e2';
select phone from update_my_profile('Dubai Parts','+971 55 765 4321','Dubai','Shop 8, Al Quoz','AE');
select 1 from activate_role('vendor');
select whatsapp from save_vendor_profile('Dubai Parts','Retail Shop',2012,'055 765 4321','Al Quoz','Dubai','Shop 8','local','Same day','Medium','{new}','{"Brake System"}','{}');
select 1 from submit_vendor_document('trade_license','00000000-0000-0000-0000-0000000000e2/tl.pdf','tl.pdf');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ad';
select admin_review_document(id, true) from vendor_documents where status='pending';
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e2';
select part_name, area from vendor_feed();
select price, currency from place_bid((select request_id from vendor_feed() where part_name='Brake discs'), 950,'new','In Stock','Same day',3,'7 days',null);
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select vendor_label, price, currency from get_request_bids((select id from my_requests() where part_name='Brake discs'));
select agreed_price, currency from accept_bid((select bid_id from get_request_bids((select id from my_requests() where part_name='Brake discs')) limit 1));
select display_name, whatsapp, agreed_price, currency, country_code from get_match_contact((select match_id from my_requests() where part_name='Brake discs'));
\echo '--- T24 verified vendor cannot switch country; bad PK number rejected'
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e2';
select update_my_profile('Dubai Parts','+971 55 765 4321','Dubai','Shop 8, Al Quoz','PK');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ad';
select update_my_profile('Admin','12345','Karachi','x','PK');
