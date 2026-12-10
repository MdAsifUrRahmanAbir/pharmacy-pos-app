# Pharmacy POS

Medicine point of sale for retail pharmacies and drug stores — phone **and**
tablet. Flutter + Riverpod 3 + go_router + Cloud Firestore (offline-first).
Built from the Mini Sale POS codebase; same data model and Firestore rules,
with a pharmacy-friendly UI.

## Connect your new Firebase project

The Firebase config of the old app was removed on purpose. To connect the new
project:

1. Create a Firebase project, enable **Cloud Firestore**.
2. Add an Android app with package **`com.amisysx.pharmacypos`** (iOS bundle
   id is the same).
3. From this folder run:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This writes `lib/firebase_options.dart`, `android/app/google-services.json`
   and `ios/Runner/GoogleService-Info.plist`.
4. Deploy the rules: `firebase deploy --only firestore:rules`
   (Cloud Functions in `functions/` are only needed for Google Play billing).
5. Seed `subscription_plans` and `app_config/public` from your admin site
   (see `docs/DATABASE.md`), or temporarily enable `DemoSeed` in `main.dart`.
6. App Check: register the debug token logged on first run, then enforce.
7. Release signing: add `android/key.properties` + keystore (not copied from
   the old project).

## What's pharmacy-specific

| Area | What it does |
|---|---|
| **Medicine database** | 21,600+ Bangladeshi medicines bundled (`assets/data/medicines.tsv`, built from `medicine.csv`). *Add medicine → Pick from medicine database* fills brand, generic, strength, dosage form, company, unit and MRP |
| **Medicine details** | Generic name, strength, company, rack / shelf, *Prescription required (Rx)* on every medicine — all optional, old data still loads |
| **Search** | Sell, Medicines and stock pickers search brand, generic, company, strength, rack and barcode |
| **Batches & expiry** | Batch-wise stock with FEFO selling (soonest expiry first); expired batches can't be sold; "expiring soon" = 90 days |
| **Expiry alerts** | Home card with expired / expiring counts → opens Medicines filtered to *Expiring* |
| **Rx check** | Checkout asks the pharmacist to confirm the prescription when the bill has Rx-only medicines; *Rx only* filter on Medicines |
| **Bills** | Line names print as brand + strength ("Napa 500 mg"); pharmacy drug licence no. and pharmacist on receipts / PDFs |
| **Tablet** | Side navigation rail; counter shows the medicine grid **and** the live bill side by side; two-column checkout |
| **Roles** | *Pharmacist* role sells with cashier permissions |
| **Look** | Clinical teal-green palette, medicine icons per dosage form, new logo and launcher icons |

## Base features (inherited)


| Area | What it does |
|---|---|
| **Dashboard** | Greeting, today's sales / orders / profit, quick-action chips, store overview cards, 7-day chart, recent sales, low-stock bell |
| **Sell (POS)** | Product grid with search + category chips, tap to add (fly-to-cart animation, bouncing cart), long-press for exact/fractional qty & price, **continuous barcode scanning**, custom items |
| **Checkout** | Steppers, swipe-to-remove, customer picker (or quick add), served-by employee, flat/% discount, the shop's own payment methods + Due, **split payment** (e.g. cash + bKash; only cash gives change), quick-cash buttons, live change & due, **hold sale** |
| **Hold sale** | Park a cart (optional name, e.g. "Table 3") and serve the next customer; resume from the Sell screen on any phone of the shop. Stock is re-checked on resume |
| **Payment methods** | Owner adds / renames / hides methods (Cash, Card, bKash, Nagad, bank…) with an optional wallet number shown at checkout |
| **Damage & waste** | Record damaged, expired, wasted or lost stock (value at purchase price), filter by month and reason, swipe to undo; the stock sheet's *Remove* asks for a reason; reports subtract it from net profit |
| **Invoices** | Grouped by day with daily totals, filters (Today / Paid / Due), receipt view (one *Paid* line per payment method), **print & share PDF (80 mm)**, receive due payments, void (restocks + reverses customer totals) |
| **Products** | Grid with low-stock filter, add/edit with barcode scan, cost & margin, units (pcs, kg, ltr…), stock tracking on/off, quick stock adjust |
| **Customers** | Totals spent / due / visits, purchase history, call button |
| **Expenses** | Monthly periods, category chips, grouped list, swipe to delete |
| **Sales report** | Presets + custom range, metrics, daily chart, top products, payment & expense breakdown, **PDF export** |
| **Employees** | Own sign-in (email + **PBKDF2-hashed** password, works on their own phone), role, active, optional NID number + document photo; plan employee limit; soft remove |
| **Shop settings** | Name, owner, business type, phone, address, currency symbol, receipt footer |
| **Accounts** | Welcome → Create account (name, email, WhatsApp, password, address, country) or Sign in; Privacy Policy in an in-app WebView; WhatsApp help |
| **Subscription** | Plans from Firestore, priced in USD for every country, one free trial per shop and phone number, manual bKash / Nagad payment (Google Play Billing built in but hidden), expiry → read-only mode |
| **Roles** | Owner (everything, incl. payment methods) · Manager (no staff / subscription / payment methods; can record damage & waste) · Cashier / Staff (Sell incl. hold / resume, Invoices, Customers, Products view-only) |

**Offline-first.** Firestore's offline cache is on, so the shop keeps working
with no internet: selling, invoices, collecting dues, voiding, products and
stock, customers and expenses are saved on the phone instantly and sent to
Firebase automatically when the network is back.

- A pill at the top of every screen shows the state: **red pulsing dot —
  Offline** (changes saved on this phone) → **Syncing…** when the net returns
  → **All changes synced**, then it hides (`core/network/connectivity_service.dart`,
  `sync_status_controller.dart`, `widgets/utility/connection_pill.dart`).
- Actions that need the server's answer — create account, first sign-in on a
  new phone, start the free trial, submit a payment, add / edit employees —
  say "You're offline…" straight away instead of spinning.
- Read-only / expiry checks keep working offline using the last measured
  server-clock offset.

## Setup

```bash
# 1. Generate the platform folders (keeps lib/, pubspec, assets, test)
flutter create . --org com.yourcompany --project-name mini_pos --platforms=android,ios
flutter pub get

# 2. Connect Firebase (overwrites lib/firebase_options.dart)
dart pub global activate flutterfire_cli
flutterfire configure

# 3. Deploy the Firestore rules (and, on the Blaze plan, the functions)
firebase deploy --only firestore:rules
cd functions && npm install && cd .. && firebase deploy --only functions
```

**Firebase console**

1. No Authentication setup is needed.
2. On start the app creates `subscription_plans/*` and `app_config/public`
   when they're missing (`lib/demo_seed.dart`). After that edit plans,
   prices and the bKash / Nagad numbers in the console or the admin site —
   the app reads them from Firestore only, and the seed never overwrites
   them.
3. **App Check**: register the Android app with **Play Integrity** and the
   iOS app with **App Attest**. Debug builds use the debug provider — add
   the debug token printed in the log under *App Check → Apps → Manage
   debug tokens*. When the metrics look healthy, click **Enforce** for
   Firestore. Without Firebase Auth this is the main thing keeping other
   clients out of your database.
4. **Demo data** (`seedDemoData` in `lib/demo_seed.dart`): when the
   project has no accounts at all, the app creates two separate demo shops,
   each under its own `tenants/{tenantId}` with a 30-day trial, products,
   customers, a week of sales and this month's expenses:

   | Shop | Sign in (password `123456`) |
   |---|---|
   | Mini Mart & Cafe (grocery + cafe) | `admin@minipos.com` (Owner), `test@minipos.com` (Cashier) |
   | Shifa Pharmacy (medicines with expiry lots) | `pharmacy@minipos.com` (Owner) |

   To seed again, delete all Firestore data and restart the app. Shops
   created with *Create account* start empty. Set `seedDemoData` to
   `false` for production.

**Android** — `android/app/build.gradle(.kts)`: `minSdk = 23` (or higher).

**iOS** — add to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Scan product barcodes and take document photos.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Attach an employee document photo.</string>
```

Set the iOS deployment target to 15.5+ in `ios/Podfile` (`platform :ios, '15.5'`) — needed by the barcode scanner and Firebase.

## Rebrand (name, logo, package)

- **App name**: `lib/core/constants/app_info.dart` (`appName`), Android `android:label`, iOS `CFBundleDisplayName`.
- **Logo**: replace `assets/logo/logo.png` (used on splash, dashboard avatar, More tab). For launcher icons add `flutter_launcher_icons`.
- **Package / bundle id**: pass `--org` to `flutter create` above, or change `applicationId` / `namespace` (Android) and the bundle id (iOS). Re-run `flutterfire configure` after.
- **Dart package name**: all imports inside `lib/` are relative, so renaming `name:` in `pubspec.yaml` only needs the imports in `test/` updated.

## Project structure

Same conventions as SalesysX: feature-first, Riverpod, repository pattern,
thin `<feature>_screen.dart` → `Responsive(mobile, tablet)`.

```
lib/
├── main.dart                 # Firebase init, App Check, offline cache, theme, router
├── demo_seed.dart            # plans + app_config, and two demo shops for an empty project
├── firebase_options.dart     # placeholder → replaced by flutterfire configure
├── core/
│   ├── constants/            # AppColors, AppSizes, AppStrings, AppDurations, Catalog, PaymentMethod…
│   ├── network/              # FirebaseClient (all Firestore access) + exception mapping
│   ├── session/              # AuthSessionController (auth → users → tenant), AccessGuard
│   ├── services/pdf_service  # receipt + report PDFs, print/share
│   ├── theme/                # AppTheme (Outfit font), AppTextStyles
│   ├── utils/                # formatters, validators, parsers, ServerClock, PhoneUtils
│   └── widgets/common|utility# cards, chips, buttons, stat strip, animations, sheets…
├── routes/                   # route_names, app_router, page transitions
└── features/
    ├── common_models/        # Product, Customer, Sale(+Item), Expense, Employee, ShopSettings, ReportSummary,
    │                         # Tenant, AppUser (+AppRole), SubscriptionPlan, AppConfig
    ├── onboarding/ (welcome)  auth/ (login, register)  legal/ (policy WebView)
    ├── subscription/ (plans, trial, Play Billing)  account_status/
    ├── dashboard/  sell/ (+ hold sale)  barcode_scanner/  products/  invoices/
    ├── customers/  expenses/  employees/  reports/  shop_settings/
    ├── payment_methods/  stock_losses/ (damage & waste)
    ├── main_shell/ (bottom nav)  more/  splash/
    └── <feature>/data/repositories + presentation/{controllers,states,screens,widgets}
```

## Firestore data

```
subscription_plans/{planId}        seeded by demo_seed.dart; read-only for apps
app_config/public                  paymentMode, whatsappNumber/Message, privacyUrl, termsUrl, manualPayment
users/{id}                         tenantId, role (owner|manager|cashier|staff), name, email, phone, active,
                                   passwordHash, passwordSalt, passwordIterations, passwordAlgorithm, lastSeenAt
trial_claims/{phoneE164}           tenantId, claimedAt — one free trial per phone number
play_tokens/{purchaseToken}        written by Cloud Functions only
tenants/{tenantId}                 ownerId, shopName, ownerName, phone (WhatsApp, E.164), email, address, businessType,
                                   country, currency, employeeCount, subscription{…}, createdAt, updatedAt
tenants/{tenantId}/products|customers|sales|expenses/{id}
tenants/{tenantId}/payment_methods/{id}    owner's payment methods (empty = Cash / Card / Mobile banking)
tenants/{tenantId}/held_sales/{id}         carts on hold (stock not reserved)
tenants/{tenantId}/stock_losses/{id}       damage & waste, written with the stock decrement
tenants/{tenantId}/employees/{id}  profile (same id as the users doc)
tenants/{tenantId}/settings/shop
tenants/{tenantId}/payment_requests/{id}   manual mode only
```

`subscription` =
`{planId, planName, status, startedAt, expiresAt, maxEmployees, trialStartedAt, source, playPurchaseToken}`
with `status` one of `none | trial | active | pending_payment | expired | cancelled`.
Product, customer, sale, expense and settings docs keep their old fields —
only the path moved. A sale is still one atomic batch with the stock
decrements and the customer's totals; no composite indexes are needed.

> **Existing single-shop data** under the old root collections (`products`,
> `sales`…) is not migrated automatically. Copy it under
> `tenants/{ownerUid}/…` (e.g. with a one-off Admin SDK script) if you need it.

## Accounts, roles and read-only mode

- Sign in: the email is looked up in `users`, the typed password is checked
  against the stored PBKDF2 hash, and the user id is remembered on the
  device. Create account writes the shop, the owner account (hashed
  password), shop settings and the owner's staff profile in one commit.
- Launch routing (`routes/app_router.dart`): not signed in → Welcome;
  inactive → Account disabled; `subscription.status == "none"` →
  Subscription (owner) / Waiting for owner (staff); otherwise the main shell.
- Read-only: once `expiresAt` passes (checked against the **server clock**
  — `users/{id}.lastSeenAt` is written with a server timestamp on start
  and read back), every add / edit / checkout opens a "Renew" sheet;
  viewing, searching, printing and sharing keep working. The rules block
  the same writes.
- Employees: the owner sets their email and password (hashed before
  saving); a new password can be set from the edit form. Removing an
  employee sets `active: false`.

## Admin website

`../mobile_pos_admin` (Flutter web) manages shops, subscriptions, manual
payments, plans, owners and app settings. Admins sign in against
`admins/{id}` and every admin write carries the `admin_gate` key, which
`firestore.rules` checks. The full database design (collections, fields,
flows, rules, admin-panel checklist, trial-claims guide) is in
[`docs/DATABASE.md`](docs/DATABASE.md) — a copy lives in the admin project.

## Payments

For now subscriptions are **paid manually**: the owner sends bKash / Nagad
to the numbers in `app_config/public.manualPayment`, submits the TrxID, and
the shop shows "Payment pending" until you approve it (see below).

Google Play Billing (purchase flow, `in_app_purchase`, Cloud Functions) is
built in but **hidden**. To switch it on later: set
`AppInfo.playBillingEnabled = true`, set `app_config/public.paymentMode` to
`play_billing`, and follow the steps below. Note that `verifyPlayPurchase`
currently checks the caller with Firebase Auth — it needs updating for the
no-Auth sign-in before it is enabled. A Play Store build must use Play
Billing for subscriptions and must not show other ways to pay.

### Google Play Console

1. **Monetize → Subscriptions → Create** `mini_pos_pro` with base plans
   `monthly` (1 month), `half-yearly` (6 months) and `yearly` (1 year),
   auto-renewing. Set BDT / USD prices to match `subscription_plans`.
2. **Monetize → In-app products → Create** `mini_pos_3_years` (one-time;
   grants 1095 days — longer than any Play billing period).
3. Plan docs link to these with `playProductId` / `playBasePlanId`. The
   app shows Google Play's localized price when it can load it.
4. **Setup → API access**: link the Google Cloud project and grant the
   Cloud Functions service account
   (`{project-id}@appspot.gserviceaccount.com`) *View financial data* and
   *Manage orders and subscriptions*.
5. **Monetize → Monetization setup → Real-time developer notifications**:
   topic `projects/{project-id}/topics/play-rtdn` (created on the first
   functions deploy; give `google-play-developer-notifications@system.gserviceaccount.com`
   the *Pub/Sub Publisher* role on it). Send a test notification.
6. Add licence testers and test with an internal-testing build.

### Cloud Functions (`functions/`, Node 20, TypeScript, v2)

- `verifyPlayPurchase` (callable) — checks the caller owns the tenant,
  verifies the token with the Play Developer API, writes
  `tenants/{tid}.subscription` (`status: active`, `expiresAt` from Play,
  `source: play`, `maxEmployees` from the plan) and acknowledges it. A
  token can unlock only one shop (`play_tokens/{token}`).
- `playRtdn` (Pub/Sub `play-rtdn`) — renewals, cancellations, expiry and
  refunds update the tenant.
- Needs the **Blaze** plan. The package name defaults to
  `com.amisysx.minipos` (`PLAY_PACKAGE_NAME` param).

### Manual payments — admin approval

In the console open `tenants/{tid}/payment_requests` and check the TrxID.
Then edit `tenants/{tid}` → `subscription`:

| Field | Value |
|---|---|
| `planId` / `planName` | e.g. `yearly` / `Yearly` |
| `status` | `active` |
| `startedAt` | now (timestamp) |
| `expiresAt` | now + the plan's `durationDays` (timestamp) |
| `maxEmployees` | the plan's value (`null` = unlimited) |
| `source` | `manual` |
| `trialStartedAt` | leave as is |

and set the payment request's `status` to `approved`.

## Security

- Without Firebase Auth the rules can't tell who is calling, so they can't
  keep one shop's data from another or enforce roles (the app does both).
  They still enforce, for everyone: read-only after expiry, only the one
  free trial (once per shop and per phone number via `trial_claims`) and
  "payment pending" as subscription changes from the app — paid plans are
  set only by you in the console — the employee limit, data shape and no
  plain-text passwords. Turn on **App Check enforcement** before release.
- Rules tests: `cd firestore-tests && npm install && npm test` (starts the
  Firestore emulator; needs Java 11+).
- Passwords are never stored in plain text: PBKDF2-HMAC-SHA256, 60,000
  iterations, random 16-byte salt per account, computed in a background
  isolate.
- NID photos are compressed (≈60–150 KB) and stored as base64 in the
  employee document, so no Firebase Storage setup is needed.

## TODO

- Web admin panel: approve manual payments, deactivate shops.
- Switch on Google Play Billing (see Payments) and plan changes on Play.
- Bangla localisation.
- Multiple shops per owner.

## Notes

- Receipts/report PDFs use the built-in PDF font (Latin). A non-Latin
  currency symbol prints as "Tk"; product names in Bangla need a Bangla font
  added to `PdfService`.
- `flutter test` runs the unit tests in `test/` (cart math, split payments,
  hold / resume, stock lots and losses, plan parsing, prices / currency, days
  left, read-only, employee limit).

## CI / CD

`.github/workflows/android-release.yml` runs on every push to `master` (and
by hand from the Actions tab): analyze → test →
`flutter build apk --release --target-platform android-arm,android-arm64,android-x64 --split-per-abi`,
then publishes the three APKs (`shopx-pos-<version>-armeabi-v7a|arm64-v8a|x86_64.apk`)
as a GitHub **Release** of this repo tagged `v<version>-build<run>` (the
Releases page) and as a 30-day workflow artifact. APKs are not committed to
git — binaries in history would bloat every clone.

Release builds are signed with `android/key.properties`, which is
git-ignored, so the workflow rebuilds it from repository secrets
(Settings → Secrets and variables → Actions). The build stops with a clear
error if any is missing:

| Secret | What |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 android/app/upload-keystore.jks` (PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("android\app\upload-keystore.jks"))`) |
| `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD` | `keyAlias`, `keyPassword`, `storePassword` from `android/key.properties` |
