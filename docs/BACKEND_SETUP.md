# PartPulse — Backend setup (Supabase)

Stack: **Supabase Auth (Google)** + **PostgreSQL** (all rules in SQL functions) + **Supabase Storage** (business documents) + **Edge Functions** (Google Play receipt check, push) + **FCM** (push notifications) + **Google Play Billing** (token top-ups).

## 1. Create the project
1. supabase.com → New project → region **Mumbai (ap-south-1)** or **Singapore** (closest to Pakistan).
2. Database → Extensions → enable **pg_cron**.
3. Install the CLI and push the schema:
   ```bash
   npm i -g supabase
   supabase login
   supabase link --project-ref <your-ref>
   supabase db push          # runs supabase/migrations/*.sql in order
   ```
4. Check: Database → Cron Jobs shows `partpulse-expire-stale` every 10 minutes.

## 2. Google sign-in
1. Google Cloud Console → APIs & Services → Credentials:
   * **Web** OAuth client → copy the Client ID + secret.
   * **Android** OAuth client → package `com.partpulse.app` + SHA-1 of your signing key
     (`keytool -list -v -keystore <keystore>`; add the Play App Signing SHA-1 too).
2. Supabase → Authentication → Providers → Google → enable, paste Web client ID + secret.
   Also add the Web client ID under "Authorized Client IDs".

## 3. Run the app against Supabase
```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon key> \
  --dart-define=GOOGLE_WEB_CLIENT_ID=<web client id>.apps.googleusercontent.com
```
Without these defines the app runs in **demo mode** (in-memory, fake payments, yellow banner).

## 4. Token purchases (money goes to the app owner)
Tokens are digital items used inside the app, so Google Play requires **Google Play Billing**.
Google collects the payment (cards, and wallets where Google supports them) and pays out to the owner's
merchant account in Play Console.
1. Play Console → Monetize → In-app products → create **consumable** products
   `tokens_50`, `tokens_150`, `tokens_500` and set PKR prices (IDs must match `token_packages`).
2. Google Cloud → create a **service account**, give it access in Play Console → Users & permissions
   (View financial data + Manage orders). Download its JSON key.
3. Secrets + deploy:
   ```bash
   supabase secrets set GOOGLE_SERVICE_ACCOUNT_JSON="$(cat service-account.json)"
   supabase secrets set ANDROID_PACKAGE_NAME=com.partpulse.app
   supabase functions deploy verify-play-purchase
   ```
Flow: app buys → sends receipt to `verify-play-purchase` → Google confirms → `credit_play_purchase()`
adds tokens once (a receipt can never be credited twice).

## 5. Push notifications (FCM)
Every event already writes a row to `public.notifications` (shown in the in-app bell).
To also send phone pushes:
1. Create a Firebase project for `com.partpulse.app`, add `google-services.json` to `android/app/`,
   add `firebase_core` + `firebase_messaging` to pubspec, and after sign-in call
   `rpc('register_device', {'p_token': await FirebaseMessaging.instance.getToken()})`.
2. `supabase secrets set PUSH_WEBHOOK_SECRET=<random string> FIREBASE_PROJECT_ID=<id>`
   then `supabase functions deploy send-push --no-verify-jwt`.
3. Database → Webhooks → on `notifications` INSERT → POST to the `send-push` URL with header
   `x-webhook-secret: <same string>`.

## 6. Admin: approving vendor documents
Make yourself admin once (SQL editor):
```sql
insert into user_roles (user_id, role) select id, 'admin' from profiles where email = 'you@gmail.com';
```
Pending documents: `select * from vendor_documents where status = 'pending';`
(open the file from Storage → vendor-docs). Approve or reject with:
```sql
select admin_review_document('<document id>', true);                    -- approve -> store goes live
select admin_review_document('<document id>', false, 'Image not clear'); -- reject
```
(Run these signed in as the admin, e.g. from a small admin panel; or temporarily from the SQL editor
by replacing the admin check.)

## 7. Rules you can change without a new APK
`update app_settings set vendor_bid_cost = 25, customer_accept_cost = 5, signup_bonus_tokens = 50,
bid_ttl = '3 days', request_ttl = '3 days', token_ttl = '60 days';`

## 8. Countries & currency (migration 0006)
* `supabase db push` also applies `20261129000006_countries_currency.sql` (safe on a project that already has 0001–0005).
* Users pick their country in the profile. Bids, matches and the WhatsApp message use the **vendor's** currency;
  vendors see only their own country's requests unless their delivery radius is *International*.
* Add a country: insert into `public.countries` (code, name, dial_code, currency, currency_symbol) **and** add it
  to `lib/models/countries.dart` (with its city list), then ship a new APK.
* Token prices: set a price per country in Play Console (or let Play auto-convert from PKR). Google Play shows each
  buyer the price in their own currency; the app does not convert prices itself.

## 9. Light / dark mode
The app follows the phone's dark-mode setting; users can override it in Profile → Appearance (System / Light / Dark).
The launch screen also has light and dark versions (`res/drawable*/launch_background.xml`, `values*-v31/styles.xml`).

## 10. Before going live
* Release signing key (replace the debug signing in `android/app/build.gradle.kts`).
* Privacy policy URL (Play Console requires it — the app stores phone numbers and addresses).
* Supabase: enable Point-in-Time Recovery / daily backups (Pro plan).
