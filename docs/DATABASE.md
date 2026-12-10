# Pharmacy POS — Firestore database design

**Audience:** developers and coding agents working on the POS app
(`mobile_pos`) or the admin website (`mobile_pos_admin`). Both apps share one
Firestore database (the Pharmacy POS Firebase project). Treat this document as the
contract: if code and this doc disagree, fix one of them.

- Source of truth for rules: `mobile_pos/firestore.rules`
- Rules tests (emulator): `mobile_pos/firestore-tests/rules.test.js` → `npm test`
- App models: `mobile_pos/lib/features/common_models/`
- Admin models (copies — keep in sync): `mobile_pos_admin/lib/models/`
- Collection paths: `lib/core/constants/firestore_collections.dart` (both apps)

---

## 1. Principles

1. **Multi-tenant.** Every shop is a *tenant*: `tenants/{tenantId}`. All of a
   shop's business data lives **only** in subcollections under that doc.
   Nothing shop-specific is written at the root.
2. **No Firebase Authentication.**
   - POS app: email + password checked against a PBKDF2 hash in
     `users/{id}`; the signed-in user id is kept on the device.
   - Admin site: email + password checked against `admins/{id}`; writes are
     authorised by the `admin_gate` mechanism (§6).
   - Consequence: the rules **cannot** isolate tenants from each other or
     enforce roles — the apps do that. The rules enforce what does not need
     a caller identity (expiry / read-only, trial abuse, employee limit,
     shape, no plain passwords) and give admins full write access.
     **App Check enforcement** is the main protection against foreign clients.
3. **Dates** are Firestore `Timestamp`s. Server-side time
   (`FieldValue.serverTimestamp()`) is used wherever the rules compare with
   `request.time`.
4. **Money**: shop data (prices, sales, expenses) is in the shop's own currency
   (`tenants.currency`, ৳/BDT for Bangladesh). **Subscription plans** are all
   priced in one *subscription currency* chosen in the admin site
   (`app_config/public.subscriptionCurrency`, default USD / `$`).
5. **Emails** are always stored trimmed + lowercase. **Phones** of tenants are
   E.164 (`+8801711000001`).
6. **Atomic writes**: anything that touches more than one doc (sale + stock +
   customer totals, employee + account + counter, trial + claims…) is one
   batch.

---

## 2. Collection tree

```
subscription_plans/{planId}                 plans (USD), read by the app live
app_config/public                           payment mode, payment numbers, support, legal URLs
admins/{adminId}                            admin-site accounts (email + key hash)
admin_gate/current                          written with every admin write (never readable)
users/{userId}                              POS sign-in accounts (owner + staff of every shop)
trial_claims/{phoneE164 | email}            one free trial per phone and per email
play_tokens/{purchaseToken}                 Google Play (Cloud Functions only; Play is hidden for now)

tenants/{tenantId}                          the shop + its subscription
  ├─ settings/shop                          shop settings used by the POS (receipts, VAT…)
  ├─ employees/{userId}                     staff profiles (same id as users/{userId})
  ├─ products/{productId}
  ├─ customers/{customerId}
  ├─ sales/{saleId}                         invoices
  ├─ expenses/{expenseId}
  ├─ payment_methods/{methodId}             the shop's own ways to take money (owner)
  ├─ held_sales/{heldId}                    carts put on hold at the counter
  ├─ stock_losses/{lossId}                  damaged / expired / wasted / lost stock
  ├─ subscription_history/{id}              Google Play events (Cloud Functions) + admin Set plan / Extend / Expire
  └─ payment_requests/{requestId}           manual bKash / Nagad payments

(legacy, read-only) employees, products, customers, sales, expenses, settings/*
                                            the old single-shop layout; read once by
                                            LegacyMigration, never written
```

No composite indexes are required. Queries used: `users where email ==`,
`users where tenantId ==`, `users where role ==`, `admins where email ==`,
tenant subcollection range queries on one field (`createdAt`, `date`), and
`orderBy` on a single field.

---

## 3. Platform collections

### 3.1 `subscription_plans/{planId}`

| Field | Type | Notes |
|---|---|---|
| `name` | string | "Yearly" |
| `durationDays` | int | 30, 182, 365, 1095 |
| `price` | number | in the subscription currency (`app_config/public.subscriptionCurrency`). Older docs have `priceUSD` instead — still read; `priceBDT` must not exist (rules reject it) |
| `maxEmployees` | int \| null | `null` = unlimited; trial = 2 |
| `features` | string[] | shown as check rows |
| `badge` | string | "Save 25% · Most popular" |
| `highlight` | bool | blue outline in the app |
| `sortOrder` | int | display order |
| `active` | bool | hidden from the app when false |
| `isTrial` | bool | true only for `free_trial` |
| `playProductId` / `playBasePlanId` | string | Google Play ids (Play hidden for now) |
| `seedVersion` | int | **2**. Docs with a lower/missing value may be replaced once by the app seed; docs at 2 are never touched by the seed. The admin site must always write `seedVersion: 2`. |

Standard plans: `free_trial` (30 d, $0, 2 employees), `monthly` (30 d, $1.99),
`half_yearly` (182 d, $9.99), `yearly` (365 d, $17.99, highlight),
`three_years` (1095 d, $44.99). The trial plan id **must** stay `free_trial`
(the rules read it to validate trials).

Writers: admin site (any change), app seed (create missing / replace
`seedVersion < 2` once). Rules: read all; app create/one-time upgrade only.

### 3.2 `app_config/public`

| Field | Type | Notes |
|---|---|---|
| `paymentMode` | string | `"manual"` (current) \| `"play_billing"` (app also needs `AppInfo.playBillingEnabled = true`) |
| `subscriptionCurrency` | `{code, symbol}` | currency of every plan price, e.g. `{code: "USD", symbol: "$"}` or `{code: "BDT", symbol: "৳"}`. Set in admin → App settings; the POS app shows plan prices with it and stores `code` on payment requests. Missing = USD / `$`. Changing it does **not** convert prices. |
| `whatsappNumber` | string | digits with country code, `8801…` |
| `whatsappMessage` | string | greeting for "Chat with us" |
| `privacyUrl`, `termsUrl` | string | shown in the in-app WebView |
| `supportEmail` | string | |
| `manualPayment.instructions` | string | shown on the payment sheet |
| `manualPayment.methods[]` | `{id, label, number}` | e.g. `{bkash, bKash, 019…}` |

Writers: admin site; app seed creates it if missing.

### 3.3 `admins/{adminId}` (admin site only)

| Field | Type | Notes |
|---|---|---|
| `email` | string | lowercase; sign-in looks it up |
| `name` | string | |
| `active` | bool | false = can't sign in / write |
| `passwordSalt` | string | base64, 16 bytes |
| `passwordIterations` | int | 60000 |
| `passwordHash` | string | `base64url(sha256(key))`, where `key = base64(PBKDF2-SHA256(password, salt, iterations, 32))` |
| `passwordAlgorithm` | string | `pbkdf2-sha256+sha256` |
| `createdAt` | timestamp | |

The first admin is `admins/seed`, created by the admin site from
`admin_seed.json` (`--dart-define-from-file`). Rules: readable (sign-in), only
`admins/seed` may be created without being an admin.

### 3.4 `admin_gate/current`

`{adminId, key, at}` — written **in the same batch** as every admin write; the
rules hash `key` and compare with `admins/{adminId}.passwordHash`, and require
`at == request.time`. Never readable. See §6.

### 3.5 `users/{userId}` — POS sign-in accounts

| Field | Type | Notes |
|---|---|---|
| `tenantId` | string | the one shop this account belongs to (never changes) |
| `role` | string | `owner` \| `manager` \| `cashier` \| `staff` (permission level) |
| `name`, `phone` | string | |
| `email` | string | lowercase, **unique across all users** (login key) |
| `active` | bool | false → app shows "Account disabled" |
| `passwordHash` | string | base64(PBKDF2-HMAC-SHA256(password, salt, iterations, 32)) |
| `passwordSalt` | string | base64, 16 random bytes |
| `passwordIterations` | int | 60000 |
| `passwordAlgorithm` | string | `pbkdf2-sha256` |
| `lastSeenAt` | timestamp | server time written on sign-in (clock sync) |
| `createdAt` | timestamp | |

- Doc id = the employee profile id in `tenants/{tid}/employees/{userId}`.
- Exactly one `owner` per tenant; its id = `tenants/{tid}.ownerId`.
- Never store a `password` field (rules reject it).
- Kept at the root (not under the tenant) because sign-in must find the
  email before knowing the shop.

### 3.6 `trial_claims/{key}` — one free trial per phone AND per email

| Field | Type | Notes |
|---|---|---|
| `tenantId` | string | the shop that used the trial |
| `claimedAt` | timestamp | server time |

- **Doc id** is either the shop's phone in E.164 (`+8801711000001`) or the
  shop's email in lowercase (`owner@shop.com`). A trial creates **both**
  (email only if the tenant has one).
- Created only when a trial starts (never for paid plans).
- Rules: create-only from the app, id must equal the claiming tenant's
  `phone` or `email`, no update/delete from the app; admins may do anything.
- Starting a trial requires, in the same commit, `trial_claims/{phone}` and
  (if the tenant has an email) `trial_claims/{email}` both pointing at this
  tenant.
- Details and admin tasks: §8.

---

## 4. Tenant collections

### 4.1 `tenants/{tenantId}`

| Field | Type | Notes |
|---|---|---|
| `ownerId` | string | `users/{ownerId}` |
| `shopName`, `ownerName`, `address`, `businessType` | string | `shopName` may start empty (app asks to set it) |
| `phone` | string | **E.164**, the owner's WhatsApp; trial-claim key |
| `email` | string | lowercase owner email; trial-claim key |
| `country` | string | ISO-2 (`BD`) |
| `currency` | string | `BDT` for BD, else `USD` (shop's sales currency) |
| `employeeCount` | int | **active non-owner** employees; drives the plan limit |
| `subscription` | map | see below |
| `suspended` | bool | admin site; when true all accounts were switched off |
| `suspendedUserIds` | string[] | accounts to reactivate on resume |
| `migrating` | bool | only `tenants/legacy` during the one-time migration |
| `createdAt`, `updatedAt` | timestamp | |

`subscription` map:

| Field | Type | Notes |
|---|---|---|
| `planId` | string \| null | e.g. `free_trial`, `yearly` |
| `planName` | string | display |
| `status` | string | `none` \| `trial` \| `active` \| `pending_payment` \| `expired` \| `cancelled` |
| `startedAt` | timestamp \| null | |
| `expiresAt` | timestamp \| null | **the only thing that decides read-only**: writes allowed iff `expiresAt > now` |
| `maxEmployees` | int \| null | copied from the plan; null = unlimited |
| `trialStartedAt` | timestamp \| null | set when the trial is used — **never cleared** |
| `source` | string \| null | `trial` \| `manual` \| `play` |
| `playPurchaseToken` | string \| null | Play only |
| `carryOverMs` | number | Play subscriptions only, written by the Cloud Functions (and increased by the admin site's **Extend**): time left on the previous plan when this purchase started, added on top of Play's expiry at every renewal. Missing = 0 |

Notes:
- `status` is informational; a plan whose `expiresAt` passed is treated as
  expired even if `status` still says `trial`/`active`.
- `pending_payment` with a future `expiresAt` keeps the shop usable until then.
- A new tenant starts with all-null subscription and `status: "none"` → the app
  sends the owner to the Subscription screen.

### 4.2 `tenants/{tid}/settings/shop`

`shopName, ownerName, phone, email, address, businessType, currencySymbol,
invoiceFooter, logoBase64, invoiceFormat ("thermal"|"a4"), thermalWidthMm (58|80),
invoiceShowLogo, invoiceShowAddress, invoiceShowPhone, invoiceShowEmail (bool),
invoicePolicy (string, ≤ 600 chars), allowDiscount, vatEnabled, vatRate, vatRegNo`.
Written at sign-up and by the owner in Shop settings (always with `merge`, so
an older app version never removes fields it doesn't know).

The `invoiceShow*` switches are missing on shops saved before they existed and
then mean **true** (everything shown, as before). They only hide the part on
invoices (screen, print, PDF, WhatsApp / email text); the profile keeps it.
`invoicePolicy` (return / exchange / warranty terms) prints above the footer
when not empty.

**Kept in sync with `tenants/{tid}`** (the admin site lists the shop doc):

| Change made in | Also updates |
|---|---|
| App → Shop settings (`ShopSettingsRepository.save`, one batch) | `tenants/{tid}`: `shopName`, `ownerName`, `address`, `businessType` |
| App start, owner (`shopProfileSyncProvider`) | the same four fields, if they differ (repairs older shops) |
| Admin → Edit shop profile | `settings/shop`: `shopName`, `ownerName`, `phone`, `email`, `address`, `businessType` |

`settings/shop.phone` / `email` are the **receipt** contact details; the
shop doc's `phone` / `email` are the owner's WhatsApp / sign-in email and the
free-trial keys, so the app never copies settings phone/email onto the shop
doc. The admin site may set both.

### 4.3 `tenants/{tid}/employees/{userId}`

`name, phone, email (lowercase), role (label: "Owner"|"Manager"|"Cashier"|"Salesperson"|"Staff"),
nidNumber, docImageBase64, active, createdAt`. Same id as `users/{userId}`.
The owner has a profile too (role `Owner`, always active). `role` here is the
display label; `users.role` is the permission level (`Salesperson`/`Staff` → `staff`).

### 4.4 `tenants/{tid}/products/{id}`

`name, nameLower, category, barcode, unit, price, cost, stock, lowStockAlert,
trackStock, batches[] ({id, qty, expiryDate|null, receivedAt}), expiryDate
(soonest expiry on hand), createdAt, updatedAt`. Stock moves use
`FieldValue.increment`. Barcodes are unique per shop (checked by the app).

### 4.5 `tenants/{tid}/customers/{id}`

`name, nameLower, phone, email, address, note, totalSpent, totalDue, visits,
lastPurchaseAt, createdAt`. Totals are maintained by sales / due collections /
voids.

### 4.6 `tenants/{tid}/sales/{id}` (invoices)

`invoiceNo ("INV-yyMMdd-HHmmss-NN"), items[] ({productId, name, price, cost, qty,
unit, batches[]? ({batchId, qty, expiryDate})}), productIds[], subtotal, discount,
vat, vatRate, total, paid, due, change, paymentMethod, tenders[]?, customerId,
customerName, customerPhone, customerEmail, employeeId, employeeName, note,
createdAt, payments[]? ({amount, method, methodId?, methodName?, at}),
lastPaymentMethod?, lastPaymentAt?`.
A sale is one batch with the product stock decrements and the customer totals.

**Payment kinds** (`paymentMethod`, `tenders[].type`, `payments[].method`,
expenses' `paymentMethod`): `cash` | `card` | `mobile` | `bank` | `other` |
`credit`. `credit` only marks a sale that is (partly) unpaid.

**Split payment** — `tenders[]` = `{methodId, name, type, amount}`, one per
payment method used at checkout (`methodId` → `payment_methods/{id}`, `name`
copied so old invoices keep it):

- `amount` is what was handed over; only `cash` may exceed the bill, and
  `change` comes out of the cash tenders. `sum(tenders.amount) == paid + change`.
- `paymentMethod` = `credit` when `due > 0`, else the largest tender's `type`
  (kept so older app versions and the admin site still read something sensible).
- Missing / empty `tenders` = a sale from before split payments (one payment of
  `paymentMethod`), or a due sale with no advance. Readers must handle both.
- Reports split each sale's `total` by tender (change off the cash, `due` as
  "Due"), so the breakdown always adds up to sales.

`payments[]` is unchanged in meaning: the **later** due collections only.

### 4.7 `tenants/{tid}/expenses/{id}`

`title, category, amount (>0), note, paymentMethod, date, createdAt`.

### 4.8a `tenants/{tid}/payment_methods/{id}` (owner)

| Field | Type | Notes |
|---|---|---|
| `name` | string | "Cash", "bKash", "City Bank card" — shown at checkout and on receipts |
| `type` | string | `cash` \| `card` \| `mobile` \| `bank` \| `other` (never `credit`) |
| `details` | string | account / wallet number shown to the cashier (optional) |
| `active` | bool | false = hidden at checkout (kept for history) |
| `sortOrder` | int | display order |
| `createdAt`, `updatedAt` | timestamp | |

- **Empty collection = defaults**: the app shows `cash`, `card`, `mobile`
  (doc ids = those keys, names "Cash", "Card", "Mobile banking"). The first
  change the owner makes writes the defaults too, in the same batch.
- The app keeps at least one method `active`. Deleting a method never
  touches old sales (they store `name`).

### 4.8b `tenants/{tid}/held_sales/{id}`

A cart put on hold to serve another customer. **Stock is not reserved** — it
is re-checked on resume (missing / sold-out lines dropped, quantities capped).

`label, lines[] ({productId ("" = custom item), name, category, unit, price,
cost, qty}), discountValue, discountType ("flat"|"percent"), customerId,
customerName, customerPhone, employeeId, employeeName, note, tenders[]
({methodId, name, amount (null = pays the rest)}), payLater, total (at hold
time), heldById, heldByName, createdAt`.

On resume the payment rows come back with their methods (ones switched off
or deleted since are skipped); typed amounts are kept only if the bill total
is unchanged.

Resuming loads it into the cart and deletes the doc (any phone of the shop
can resume). Nothing else changes when holding or discarding.

### 4.8c `tenants/{tid}/stock_losses/{id}` (damage & waste)

| Field | Type | Notes |
|---|---|---|
| `productId`, `productName`, `unit` | string | |
| `qty` | number | > 0, never more than the stock on hand |
| `unitCost` | number | product `cost` at the time |
| `value` | number | `qty × unitCost` (stored for quick reading) |
| `reason` | string | `damaged` \| `expired` \| `waste` \| `lost` \| `other` |
| `note` | string | |
| `batches[]` | `{batchId, qty, expiryDate}` | lots it came out of (expired lots first for `expired`) |
| `employeeId`, `employeeName` | string | who recorded it |
| `createdAt` | timestamp | range-queried with `orderBy createdAt` |

- Written in **one batch** with the product's `stock` decrement (`increment`)
  and new lot list. Never updated. *Undo* = delete the record + put the
  stock back into its lots, one batch (record only, if the product is gone).
- "Count correction" in the stock sheet only changes `stock`; it is not a loss.
- Reports: `stockLoss` (sum of `value`) is subtracted from net profit.

### 4.7b `tenants/{tid}/subscription_history/{id}`

Written by the Cloud Functions (Admin SDK) and by the admin site; the app
only reads it for **Subscription history**, together with `payment_requests`
(manual payments) and `subscription.trialStartedAt` (the free trial). The
admin site lists the same rows under **Plan history** on the shop page.

Google Play rows: `source ("play"), status ("pending"|"active"|"cancelled"|"expired"|"failed"|"refunded"),
planId, planName, startedAt, expiresAt, tokenHash, createdAt`.

Admin rows (random id): `source ("admin"), status ("planSet"|"extended"|"expired"),
planId, planName, startedAt, expiresAt, days (extended only), createdAt`.
Rows without `source` are Play's. The id is
`{tokenHash}_{status}_{expiresAtMillis}`, so repeated notifications don't add
rows; a `pending` row is removed once the purchase settles.

A pending or failed Play purchase **grants nothing**: only
`subscription.status` changes, the shop keeps the plan and `expiresAt` it
already had. Only `active` / `cancelled` (paid up) set a new `expiresAt`.

### 4.8 `tenants/{tid}/payment_requests/{id}`

| Field | Type | Notes |
|---|---|---|
| `planId`, `planName` | string | the plan the owner chose |
| `amount` | number | plan price |
| `currency` | string | the subscription currency `code` at the time of payment |
| `method` | string | `bkash` / `nagad` (ids from `app_config`) |
| `senderNumber`, `trxId` | string | entered by the owner |
| `status` | string | `pending` → `approved` \| `rejected` |
| `createdAt`, `reviewedAt` | timestamp | |
| `approvedPlanId`, `approvedPlanName` | string | set by the admin site on approve: the plan actually activated (may differ from the one asked for) |
| `startedAt`, `expiresAt` | timestamp | set on approve: the activated period. The admin site starts it after the current end date, so days left are never lost |

App creates (status `pending`, allowed even when expired) and sets
`subscription.status = "pending_payment"` in the same batch. Only an admin may
update or delete.

---

## 5. Flows (exact writes)

| Flow | Who | Writes (one batch unless noted) |
|---|---|---|
| **Create account** | app | `tenants/{tid}` (status none, `ownerId`, `employeeCount 0`) + `users/{uid}` (owner, hash) + `settings/shop` + `employees/{uid}` (Owner) |
| **Sign in** | app | read `users where email ==`, verify hash, then update `users/{id}.lastSeenAt` |
| **Start free trial** | app | `trial_claims/{phone}` + `trial_claims/{email}` + `tenants/{tid}.subscription = {free_trial, trial, startedAt=server, expiresAt≤now+31d, maxEmployees 2, trialStartedAt=server, source trial}` |
| **Pay manually** | app | `payment_requests/{id}` (pending) + `tenants/{tid}.subscription.status = pending_payment` |
| **Approve payment** | admin | `tenants/{tid}.subscription = {plan, active, start, expires, maxEmployees, trialStartedAt kept, source manual}` + request `status approved, reviewedAt` (+ gate) |
| **Reject payment** | admin | request `rejected` + `subscription.status` back to previous (`trial`/`active` if still valid, else `expired` or `none`) |
| **Set plan / Extend / Expire now** | admin | `tenants/{tid}.subscription…` (keep `trialStartedAt`) |
| **Add employee** | app (owner) | `users/{id}` (hash) + `employees/{id}` + `tenants/{tid}.employeeCount +1` — rules check the plan limit |
| **Edit / (de)activate employee** | app / admin | `employees/{id}` + `users/{id}`; toggling `active` moves `employeeCount` ±1 |
| **Remove employee** | app | `active:false` on both + `employeeCount -1` (soft delete) |
| **Sale** | app | `sales/{id}` + `products/*` (stock −, lots) + `customers/{id}` totals |
| **Void sale** | app (owner/manager) | delete sale + restock lots + reverse customer totals |
| **Collect due** | app | `sales/{id}` paid/due/payments (+ `methodId`, `methodName`) + `customers/{id}.totalDue` |
| **Edit payment methods** | app (owner) | `payment_methods/{id}` (+ the three defaults on the first change) |
| **Hold sale / discard** | app | create / delete `held_sales/{id}` |
| **Resume held sale** | app | delete `held_sales/{id}` (the cart is rebuilt on the device) |
| **Record damage / waste** | app (owner/manager) | `stock_losses/{id}` + `products/{id}` stock − and lots |
| **Undo damage / waste** | app (owner/manager) | delete `stock_losses/{id}` + `products/{id}` stock + and lots |
| **Suspend / resume shop** | admin | all `users` of the tenant `active:false` (+ `suspended`, `suspendedUserIds`) / reverse |
| **Legacy migration** | app | first sign-in of an old account copies root data into `tenants/legacy` (`migrating:true` → `false`) |

Invariants every writer must keep:
- `employeeCount` == number of **active, non-owner** employees.
- `users/{id}.tenantId` never changes; `users.email` unique; ids match `employees/{id}`.
- `trialStartedAt` is never cleared once set.
- A tenant that used the trial has claims for its phone and email (see §8 for
  admin-created trials).
- Plans written by the admin carry `seedVersion: 2` and no `priceBDT`.

---

## 6. Security rules summary

| Path | Read | Write (app) | Admin |
|---|---|---|---|
| `subscription_plans/*` | all | create valid plan; one-time seed upgrade | all |
| `app_config/public` | all | create once | all |
| `admins/*` | all (sign-in lookup) | create `admins/seed` once | all |
| `admin_gate/*` | none | — | written with every admin batch |
| `users/*` | all | create with shop/profile in same commit; update without moving tenant; no `password` | all |
| `trial_claims/*` | all | create for own phone/email only; never update/delete | all |
| `tenants/{tid}` | all | create (status none); profile; `employeeCount ±1` (limit); trial start; `pending_payment` | all |
| `…/products, customers, sales, expenses` | all | only while `expiresAt > now` (or `migrating`) + shape checks | all |
| `…/payment_methods` | all | while active; `name` non-empty, `type` a known kind (not `credit`), `active` bool | all |
| `…/held_sales` | all | while active; `lines` non-empty list, numeric `total` | all |
| `…/stock_losses` | all | create while active (`productId`, `qty > 0`, `unitCost`, known `reason`); **no update**; delete while active | all |
| `…/employees` | all | owner profile at sign-up; staff only with counter +1 and room in the plan | all |
| `…/settings/shop` | all | while active, or status `none`/`pending_payment` | all |
| `…/payment_requests` | all | create `pending` with a TrxID (also when expired) | all |

**Admin authorisation (`isAdmin()`):** a write is an admin write when the same
batch also writes `admin_gate/current = {adminId, key, at: serverTimestamp()}`
and `sha256(key)` (base64url) equals `admins/{adminId}.passwordHash`, the admin is
`active`, and `at == request.time`. The admin site's `FirebaseClient` adds the
gate to every batch after sign-in (`setAdminKey`). **Every admin write must go
through a batch that includes the gate**, otherwise it is treated as an app
write and most admin operations are rejected.

Run `cd mobile_pos/firestore-tests && npm test` after any rules change.

---

## 7. What the admin panel must do (checklist for the admin agent)

1. **Use these exact shapes.** Models in `mobile_pos_admin/lib/models/` are
   copies of the app's — when a field changes here, change both. Sales now
   carry `tenders[]` and the payment kinds include `bank` / `other`
   (§4.6); `payment_methods`, `held_sales` and `stock_losses` are new
   (§4.8a–c) — the admin site only needs to read them, if at all.
2. **Every write through the gated batch** (`FirebaseClient.runBatch` /
   `setDocument` with `setAdminKey` set).
3. **Plans:** write the whole doc with `price` (in the subscription
   currency) and `seedVersion: 2`; never `priceBDT`; keep `free_trial` as
   the trial id. Show prices with `app_config/public.subscriptionCurrency`.
4. **Subscriptions:** always keep `trialStartedAt`; set `source` (`manual`,
   or `trial` for the free-trial plan); `maxEmployees` from the plan unless
   overridden. Expiry = start + plan days. When a shop still has time left,
   consider defaulting the start to its current `expiresAt` so paid time
   adds on instead of overlapping.
5. **Payments:** approve = subscription + request status in one batch;
   reject = request `rejected` + status back (see §5).
6. **Accounts:** emails lowercase + unique across `users`; passwords hashed
   with the app's PBKDF2 (60000 iterations, 16-byte salt); mirror name /
   email / phone / role / active to `tenants/{tid}/employees/{id}`; toggling
   `active` of a non-owner moves `employeeCount` ±1.
7. **Create shop:** same docs as the app's Create account (§5). If the admin
   starts the shop on `free_trial`, **also create the trial claims** (§8.4).
8. **Trial claims page:** see §8.5.

---

## 8. Trial claims — guide

### 8.1 Why

- `subscription.trialStartedAt` stops the **same shop** from a second trial.
- `trial_claims/{phone}` and `trial_claims/{email}` stop a **new shop** made
  with the same phone **or** the same email from getting another trial.

### 8.2 How the app uses them (`SubscriptionRepository.startTrial`)

1. `trialStartedAt` set → "This shop has already used its free trial."
2. Read `trial_claims/{phone}` and `trial_claims/{email}` from the server.
   A claim with another `tenantId` → "A free trial was already used with this
   phone number / email address". A claim with this tenant's id (earlier
   half-finished attempt) is reused.
3. One batch: create the missing claims + set the trial subscription. The
   rules reject the trial unless both claims exist after the commit.

### 8.3 Console tasks (works today)

| Task | Steps |
|---|---|
| **See who used a trial with a number/email** | Firestore → `trial_claims` → open doc `+8801…` or `name@mail.com` → `tenantId` → open `tenants/{tenantId}` |
| **Allow a number/email to get a trial again** | Delete that `trial_claims` doc (both phone and email docs if both should be freed). The *same shop* still can't, because its `trialStartedAt` is set — only a different shop with that phone/email can. |
| **Give the same shop a second trial** (exception) | Delete its two claims **and** set `tenants/{tid}.subscription.trialStartedAt = null` and `status = "none"`/`"expired"`; the owner can then start it in the app. Better: just use the admin site's *Set plan* / *Extend*. |
| **Shop changed its phone/email** | Old claims stay (correct — that number/email used a trial). New claims are only made on a future trial, which the shop can't start anyway. |
| **Before re-seeding demo data** | Delete all of `trial_claims` together with everything else; the demo shops claim `+8801711000001`, `+8801722000002`, `admin@minipos.com`, `pharmacy@minipos.com`. |

### 8.4 When the admin gives a free trial

The admin bypasses the trial rule, so the app doesn't create claims. To keep
"one trial per phone / email" true, the admin site should — in the same gated
batch as the subscription — write:

```
trial_claims/{tenant.phone}        { tenantId, claimedAt: serverTimestamp }
trial_claims/{tenant.email lower}  { tenantId, claimedAt: serverTimestamp }   (if email not empty)
```

Only when those docs don't exist yet, or already belong to this tenant. If a
claim belongs to **another** tenant, warn the admin ("this phone/email already
used a trial in shop X") and let them decide.

### 8.5 Admin panel feature spec: "Trial claims"

Add a page (sidebar item **Trial claims**) and a card on the shop detail page.

**Repository** (`features/trials/data/trial_claims_repository.dart`):
- `watchClaims()` — stream `trial_claims` (all docs; small collection), map to
  `{key, tenantId, claimedAt, kind: key.startsWith('+') ? phone : email}`,
  newest first.
- `watchClaimsForTenant(tid)` — `trial_claims where tenantId == tid`.
- `findClaim(key)` — get `trial_claims/{normalised key}` (phone → E.164 via
  `PhoneUtils.toE164`, email → trim + lowercase).
- `deleteClaim(key)` — gated batch delete.
- `resetTrial(tenant, {bool deleteClaims})` — gated batch: optionally delete
  the tenant's claims; set `subscription.trialStartedAt = null` and, if the
  status is `trial`/`expired`/`none` and the plan is expired, `status = "none"`.
- `createClaims(tenant)` — used by *Set plan* / *Create shop* when the plan
  is `free_trial` (§8.4).

**Trial claims page:**
- Search box (phone or email) → shows the matching claim and the shop it
  belongs to (link to shop detail), or "Not used — this phone/email can start
  a trial".
- Table: key, type (phone/email), shop name (join with `shopsProvider`),
  claimed at, actions: *Open shop*, *Delete claim* (confirm: "This phone/email
  will be able to get a free trial again in a new shop.").

**Shop detail → Subscription card:**
- Row "Trial claims": the shop's claims (phone, email) or "none".
- Button **Reset trial** (confirm dialog with a checkbox "also free the phone
  and email claims") → `resetTrial`.
- *Set plan* with the `free_trial` plan → also `createClaims`, warning if a
  claim belongs to another shop.

**Tests:** extend `mobile_pos/firestore-tests` only if rules change (they don't
need to — admins can already write `trial_claims`). Add admin unit tests for
key normalisation (`+880 1711-000001` → `+8801711000001`, `A@X.com` →
`a@x.com`).

---

## 9. Demo seed (app)

`mobile_pos/lib/demo_seed.dart` (currently **commented out**, as is its call
in `main.dart`). When enabled it creates plans + `app_config/public` if
missing, and — only when `users` is empty — two shops: *Mini Mart & Cafe*
(`admin@minipos.com` owner, `test@minipos.com` cashier) and *Shifa Pharmacy*
(`pharmacy@minipos.com`), password `123456`, each with a trial (phone + email
claims), products, customers, a week of sales and expenses — written in the
same order as the real flows so the rules accept them.
