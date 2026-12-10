/**
 * Pharmacy POS — Google Play Billing on the server.
 *
 * The app never writes a paid subscription itself. It sends the purchase
 * token here; we check it with the Google Play Developer API, then write
 * `tenants/{tenantId}.subscription` with the Admin SDK (rules don't apply).
 *
 *  - verifyPlayPurchase (callable): right after a purchase / restore.
 *  - playRtdn (Pub/Sub): Real-time Developer Notifications — renewals,
 *    cancellations, expiry, refunds.
 *
 * Requires the Blaze plan and a service account with access in Play
 * Console (see README → "Google Play Billing").
 */
import { createHash } from 'crypto';
import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { defineString } from 'firebase-functions/params';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { onMessagePublished } from 'firebase-functions/v2/pubsub';
import { logger } from 'firebase-functions/v2';
import { google, androidpublisher_v3 } from 'googleapis';

initializeApp();
const db = getFirestore();

/** Android applicationId. */
const PACKAGE_NAME = defineString('PLAY_PACKAGE_NAME', { default: 'com.amisysx.pharmacypos' });
/** Pub/Sub topic set as the RTDN topic in Play Console. */
const RTDN_TOPIC = 'play-rtdn';

const DAY_MS = 24 * 60 * 60 * 1000;

interface Plan {
  id: string;
  name: string;
  durationDays: number;
  maxEmployees: number | null;
  playProductId: string;
  playBasePlanId: string;
}

let publisherClient: androidpublisher_v3.Androidpublisher | undefined;
async function publisher(): Promise<androidpublisher_v3.Androidpublisher> {
  if (!publisherClient) {
    const auth = new google.auth.GoogleAuth({ scopes: ['https://www.googleapis.com/auth/androidpublisher'] });
    publisherClient = google.androidpublisher({ version: 'v3', auth });
  }
  return publisherClient;
}

async function plansForProduct(productId: string): Promise<Plan[]> {
  const snap = await db.collection('subscription_plans').where('playProductId', '==', productId).get();
  return snap.docs.map((d) => {
    const data = d.data();
    return {
      id: d.id,
      name: String(data.name ?? d.id),
      durationDays: Number(data.durationDays ?? 30),
      maxEmployees: data.maxEmployees == null ? null : Number(data.maxEmployees),
      playProductId: String(data.playProductId ?? ''),
      playBasePlanId: String(data.playBasePlanId ?? ''),
    };
  });
}

/** One purchase token → one shop, so a purchase can't unlock two shops. */
async function claimToken(token: string, tenantId: string, productId: string): Promise<void> {
  const ref = db.doc(`play_tokens/${token}`);
  await db.runTransaction(async (tx) => {
    const existing = await tx.get(ref);
    if (existing.exists && existing.get('tenantId') !== tenantId) {
      throw new HttpsError('already-exists', 'This purchase belongs to another shop.');
    }
    tx.set(ref, { tenantId, productId, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
}

/** Statuses that unlock the shop until `expiresAt`. */
const GRANTING = new Set(['active', 'cancelled']);

/** Short, doc-id-safe id for a purchase token. */
function tokenHash(token: string): string {
  return createHash('sha256').update(token).digest('hex').slice(0, 24);
}

/** The shop's status once a pending purchase is gone, from what it already had. */
function settledStatus(current: Record<string, unknown>): string {
  const exp = current.expiresAt as Timestamp | null | undefined;
  if (!exp) return 'none';
  if (exp.toMillis() <= Date.now()) return 'expired';
  const status = current.status as string | undefined;
  if (status && status !== 'pending_payment' && status !== 'expired' && status !== 'none') return status;
  return current.source === 'trial' ? 'trial' : 'active';
}

/**
 * One row in `tenants/{tid}/subscription_history` (shown in the app's
 * Subscription history). The id is fixed per token + status + end date, so
 * repeated notifications for the same state don't add rows. Any row still
 * "pending" for this token is removed once the purchase settles.
 */
async function logHistory(
  tx: FirebaseFirestore.Transaction,
  tenantId: string,
  token: string,
  entry: { status: string; planId: string; planName: string; startedAt?: Timestamp | null; expiresAt?: Timestamp | null },
  pendingRows: FirebaseFirestore.QuerySnapshot,
): Promise<void> {
  const h = tokenHash(token);
  const end = entry.expiresAt ? entry.expiresAt.toMillis() : 0;
  const col = db.collection(`tenants/${tenantId}/subscription_history`);
  if (entry.status !== 'pending') {
    for (const d of pendingRows.docs) tx.delete(d.ref);
  }
  tx.set(col.doc(`${h}_${entry.status}_${end}`), {
    source: 'play',
    status: entry.status,
    planId: entry.planId,
    planName: entry.planName,
    startedAt: entry.startedAt ?? null,
    expiresAt: entry.expiresAt ?? null,
    tokenHash: h,
    createdAt: FieldValue.serverTimestamp(),
  });
}

function pendingRowsQuery(tenantId: string, token: string) {
  return db
    .collection(`tenants/${tenantId}/subscription_history`)
    .where('tokenHash', '==', tokenHash(token))
    .where('status', '==', 'pending');
}

/**
 * Applies what Google Play says about a purchase.
 *
 * Only a paid state (active / cancelled-but-paid-up) unlocks the shop. A
 * purchase that is still pending (cash / bank payment not made yet) or that
 * failed grants NOTHING: the shop keeps exactly the plan and end date it
 * already had (e.g. the rest of its trial) and only shows "payment pending".
 * Before, a pending purchase was saved with Play's future expiry time, which
 * unlocked the shop without payment.
 */
async function writeSubscription(
  tenantId: string,
  plan: Plan,
  fields: { status: string; expiresAt: Date; startedAt?: Date; token: string; carryOver?: boolean },
): Promise<void> {
  const tenantRef = db.doc(`tenants/${tenantId}`);
  await db.runTransaction(async (tx) => {
    const tenant = await tx.get(tenantRef);
    if (!tenant.exists) throw new HttpsError('not-found', 'Shop not found.');
    const pendingRows = await tx.get(pendingRowsQuery(tenantId, fields.token));
    const current = (tenant.get('subscription') ?? {}) as Record<string, unknown>;
    const grants = GRANTING.has(fields.status);
    const ownPurchase = current.playPurchaseToken === fields.token;

    if (!grants && !ownPurchase) {
      // A new purchase that isn't paid (yet): keep everything the shop has.
      const pending = fields.status === 'pending_payment';
      tx.update(tenantRef, {
        'subscription.status': pending ? 'pending_payment' : settledStatus(current),
        updatedAt: FieldValue.serverTimestamp(),
      });
      await logHistory(tx, tenantId, fields.token, {
        status: pending ? 'pending' : 'failed',
        planId: plan.id,
        planName: plan.name,
      }, pendingRows);
      return;
    }

    // Days left on the plan the shop had when it bought this subscription
    // (trial, manual payment, 3 years…) are kept: Play's own expiry
    // doesn't know about them, so they are added on top and remembered
    // for every renewal of this same purchase.
    const now = Date.now();
    const currentEnd = (current.expiresAt as Timestamp | null | undefined)?.toMillis() ?? 0;
    const carryMs = ownPurchase
      ? Number(current.carryOverMs ?? 0) || 0
      : fields.carryOver && currentEnd > now
        ? currentEnd - now
        : 0;

    // This shop's own purchase lapsed (expired / on hold / paused): access
    // ends now at the latest (plus any carried-over days), never later.
    const expiresAt = grants
      ? new Date(fields.expiresAt.getTime() + carryMs)
      : new Date(Math.min(fields.expiresAt.getTime(), now) + carryMs);
    const stillUsable = expiresAt.getTime() > now;
    const status = grants ? fields.status : stillUsable ? 'cancelled' : 'expired';
    const startedAt = fields.startedAt
      ? Timestamp.fromDate(fields.startedAt)
      : (current.startedAt as Timestamp | undefined) ?? FieldValue.serverTimestamp();
    tx.update(tenantRef, {
      subscription: {
        planId: plan.id,
        planName: plan.name,
        status,
        startedAt,
        expiresAt: Timestamp.fromDate(expiresAt),
        maxEmployees: plan.maxEmployees,
        trialStartedAt: current.trialStartedAt ?? null, // never cleared
        source: 'play',
        playPurchaseToken: fields.token,
        carryOverMs: carryMs,
      },
      updatedAt: FieldValue.serverTimestamp(),
    });
    await logHistory(tx, tenantId, fields.token, {
      status,
      planId: plan.id,
      planName: plan.name,
      startedAt: startedAt instanceof Timestamp ? startedAt : null,
      expiresAt: Timestamp.fromDate(expiresAt),
    }, pendingRows);
  });
}

/** Maps a Play subscription state to our status. */
function statusFor(state: string | null | undefined): string {
  switch (state) {
    case 'SUBSCRIPTION_STATE_ACTIVE':
    case 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD':
      return 'active';
    case 'SUBSCRIPTION_STATE_CANCELED': // still usable until expiryTime
      return 'cancelled';
    case 'SUBSCRIPTION_STATE_PENDING':
      return 'pending_payment';
    default: // ON_HOLD, PAUSED, EXPIRED, PENDING_PURCHASE_CANCELED
      return 'expired';
  }
}

async function applySubscription(tenantId: string, token: string, productId?: string): Promise<void> {
  const api = await publisher();
  const { data: sub } = await api.purchases.subscriptionsv2.get({ packageName: PACKAGE_NAME.value(), token });
  const line = sub.lineItems?.[0];
  if (!line?.productId || !line.expiryTime) throw new HttpsError('failed-precondition', 'Subscription has no line item.');
  if (productId && line.productId !== productId) throw new HttpsError('invalid-argument', 'Product mismatch.');

  const owner = sub.externalAccountIdentifiers?.obfuscatedExternalAccountId;
  if (owner && owner !== tenantId) throw new HttpsError('permission-denied', 'This purchase belongs to another shop.');

  const basePlanId = line.offerDetails?.basePlanId ?? '';
  const plans = await plansForProduct(line.productId);
  const plan = plans.find((p) => p.playBasePlanId === basePlanId) ?? plans[0];
  if (!plan) throw new HttpsError('not-found', `No plan for ${line.productId}/${basePlanId}.`);

  await writeSubscription(tenantId, plan, {
    status: statusFor(sub.subscriptionState),
    expiresAt: new Date(line.expiryTime),
    startedAt: sub.startTime ? new Date(sub.startTime) : undefined,
    token,
    carryOver: true,
  });

  if (sub.acknowledgementState === 'ACKNOWLEDGEMENT_STATE_PENDING') {
    await api.purchases.subscriptions.acknowledge({
      packageName: PACKAGE_NAME.value(),
      subscriptionId: line.productId,
      token,
      requestBody: {},
    });
  }
}

/** One-time product (3 years): adds the plan's days, then consumes it so it can be bought again later. */
async function applyOneTimeProduct(tenantId: string, token: string, productId: string): Promise<void> {
  const api = await publisher();
  const { data: purchase } = await api.purchases.products.get({ packageName: PACKAGE_NAME.value(), productId, token });
  if (purchase.purchaseState !== 0) throw new HttpsError('failed-precondition', 'Purchase is not completed.');
  if (purchase.obfuscatedExternalAccountId && purchase.obfuscatedExternalAccountId !== tenantId) {
    throw new HttpsError('permission-denied', 'This purchase belongs to another shop.');
  }

  const plan = (await plansForProduct(productId)).find((p) => !p.playBasePlanId);
  if (!plan) throw new HttpsError('not-found', `No plan for ${productId}.`);

  // Idempotent: a token is granted once.
  const tokenRef = db.doc(`play_tokens/${token}`);
  if ((await tokenRef.get()).get('grantedAt')) return;

  const tenant = await db.doc(`tenants/${tenantId}`).get();
  const current: Timestamp | undefined = tenant.get('subscription.expiresAt');
  const from = Math.max(Date.now(), current ? current.toMillis() : 0);
  await writeSubscription(tenantId, plan, {
    status: 'active',
    expiresAt: new Date(from + plan.durationDays * DAY_MS),
    startedAt: new Date(),
    token,
  });
  await tokenRef.set({ grantedAt: FieldValue.serverTimestamp() }, { merge: true });

  if (purchase.acknowledgementState === 0) {
    await api.purchases.products.acknowledge({ packageName: PACKAGE_NAME.value(), productId, token, requestBody: {} });
  }
  if (purchase.consumptionState === 0) {
    await api.purchases.products.consume({ packageName: PACKAGE_NAME.value(), productId, token });
  }
}

/**
 * Called by the app after Google Play reports a purchase.
 * data: { tenantId, productId, purchaseToken }
 */
export const verifyPlayPurchase = onCall({ enforceAppCheck: false }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in first.');
  const { tenantId, productId, purchaseToken } = (request.data ?? {}) as Record<string, string>;
  if (!tenantId || !productId || !purchaseToken) throw new HttpsError('invalid-argument', 'Missing purchase data.');

  // Only the shop's owner may buy for it.
  const user = await db.doc(`users/${uid}`).get();
  if (!user.exists || user.get('tenantId') !== tenantId || user.get('role') !== 'owner' || user.get('active') !== true) {
    throw new HttpsError('permission-denied', 'Only the shop owner can manage the subscription.');
  }

  await claimToken(purchaseToken, tenantId, productId);
  const plans = await plansForProduct(productId);
  if (plans.length === 0) throw new HttpsError('not-found', `Unknown product ${productId}.`);

  try {
    if (plans.every((p) => !p.playBasePlanId)) {
      await applyOneTimeProduct(tenantId, purchaseToken, productId);
    } else {
      await applySubscription(tenantId, purchaseToken, productId);
    }
  } catch (e) {
    if (e instanceof HttpsError) throw e;
    logger.error('verifyPlayPurchase failed', e);
    throw new HttpsError('internal', 'Could not verify the purchase with Google Play. Please try again.');
  }
  return { ok: true };
});

/** Real-time Developer Notifications from Google Play. */
export const playRtdn = onMessagePublished(RTDN_TOPIC, async (event) => {
  const message = event.data.message.json as {
    subscriptionNotification?: { purchaseToken: string; subscriptionId: string; notificationType: number };
    voidedPurchaseNotification?: { purchaseToken: string; productType: number };
    testNotification?: unknown;
  };
  if (message.testNotification) {
    logger.info('RTDN test notification received');
    return;
  }

  const sub = message.subscriptionNotification;
  if (sub) {
    const token = await db.doc(`play_tokens/${sub.purchaseToken}`).get();
    let tenantId: string | undefined = token.get('tenantId');
    if (!tenantId) {
      // A renewal under a new token (upgrade / resubscribe): find the shop
      // from the obfuscated account id set at purchase time.
      const api = await publisher();
      const { data } = await api.purchases.subscriptionsv2.get({
        packageName: PACKAGE_NAME.value(),
        token: sub.purchaseToken,
      });
      tenantId = data.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? undefined;
      if (!tenantId) {
        logger.warn('RTDN for an unknown purchase token', sub);
        return;
      }
      await claimToken(sub.purchaseToken, tenantId, sub.subscriptionId);
    }
    await applySubscription(tenantId, sub.purchaseToken);
    logger.info(`Subscription ${sub.notificationType} applied to ${tenantId}`);
    return;
  }

  const voided = message.voidedPurchaseNotification;
  if (voided) {
    // Refund / chargeback: end access now.
    const token = await db.doc(`play_tokens/${voided.purchaseToken}`).get();
    const tenantId: string | undefined = token.get('tenantId');
    if (!tenantId) return;
    const tenantRef = db.doc(`tenants/${tenantId}`);
    const tenant = await tenantRef.get();
    if (tenant.get('subscription.playPurchaseToken') === voided.purchaseToken) {
      await tenantRef.update({
        'subscription.status': 'expired',
        'subscription.expiresAt': Timestamp.now(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
    await db.doc(`tenants/${tenantId}/subscription_history/${tokenHash(voided.purchaseToken)}_refunded_0`).set({
      source: 'play',
      status: 'refunded',
      planId: tenant.get('subscription.planId') ?? '',
      planName: tenant.get('subscription.planName') ?? '',
      startedAt: null,
      expiresAt: null,
      tokenHash: tokenHash(voided.purchaseToken),
      createdAt: FieldValue.serverTimestamp(),
    });
    logger.info(`Voided purchase applied to ${tenantId}`);
  }
});
