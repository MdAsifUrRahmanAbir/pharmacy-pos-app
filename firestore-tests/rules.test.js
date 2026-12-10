// Security rules tests for ../firestore.rules (build without Firebase Auth).
// Run from this folder:  npm install && npm test   (starts the emulator)

const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  writeBatch,
  serverTimestamp,
  increment,
  Timestamp,
} = require('firebase/firestore');

const DAY = 24 * 60 * 60 * 1000;
const future = (days) => Timestamp.fromMillis(Date.now() + days * DAY);
const past = (days) => Timestamp.fromMillis(Date.now() - days * DAY);

let env;
let db; // the app has no sign-in, so every request is unauthenticated

const emptySub = {
  planId: null,
  status: 'none',
  startedAt: null,
  expiresAt: null,
  maxEmployees: null,
  trialStartedAt: null,
  source: null,
  playPurchaseToken: null,
};

const activeTrial = () => ({
  planId: 'free_trial',
  status: 'trial',
  expiresAt: future(10),
  maxEmployees: 2,
  trialStartedAt: past(20),
  source: 'trial',
});

const hash = { passwordHash: 'h', passwordSalt: 's', passwordIterations: 60000 };
const sale = { items: [{ name: 'Tea', qty: 1, price: 15 }], total: 15, due: 0, paid: 15 };

async function seedShop(tid, { phone, email, subscription, employeeCount = 0 }) {
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `tenants/${tid}`), {
      ownerId: `${tid}-owner`,
      phone,
      ...(email ? { email } : {}),
      country: 'BD',
      employeeCount,
      subscription: { ...emptySub, ...subscription },
    }));
}

/** The exact writes the app's "Create account" makes. */
function registerBatch(tid, uid, { subscription = emptySub } = {}) {
  const batch = writeBatch(db);
  batch.set(doc(db, `tenants/${tid}`), {
    ownerId: uid,
    phone: '+8801700000009',
    country: 'BD',
    employeeCount: 0,
    subscription,
    createdAt: serverTimestamp(),
  });
  batch.set(doc(db, `users/${uid}`), { tenantId: tid, role: 'owner', email: 'o@x.com', active: true, ...hash });
  batch.set(doc(db, `tenants/${tid}/settings/shop`), { ownerName: 'Owner' });
  batch.set(doc(db, `tenants/${tid}/employees/${uid}`), { name: 'Owner', role: 'Owner', active: true });
  return batch;
}

/** The exact writes the app's "Start free trial" makes. */
function trialBatch(tid, phone, { withClaim = true, email = null, withEmailClaim = true } = {}) {
  const batch = writeBatch(db);
  if (withClaim) batch.set(doc(db, `trial_claims/${phone}`), { tenantId: tid, claimedAt: serverTimestamp() });
  if (email && withEmailClaim) {
    batch.set(doc(db, `trial_claims/${email}`), { tenantId: tid, claimedAt: serverTimestamp() });
  }
  batch.update(doc(db, `tenants/${tid}`), {
    subscription: {
      planId: 'free_trial',
      planName: 'Free Trial',
      status: 'trial',
      startedAt: serverTimestamp(),
      expiresAt: future(30),
      maxEmployees: 2,
      trialStartedAt: serverTimestamp(),
      source: 'trial',
      playPurchaseToken: null,
    },
    updatedAt: serverTimestamp(),
  });
  return batch;
}

/** The exact writes the app's "Add employee" makes. */
function addEmployeeBatch(tid, uid) {
  const batch = writeBatch(db);
  batch.set(doc(db, `users/${uid}`), { tenantId: tid, role: 'cashier', email: `${uid}@x.com`, active: true, ...hash });
  batch.set(doc(db, `tenants/${tid}/employees/${uid}`), { name: uid, email: `${uid}@x.com`, role: 'Cashier', active: true });
  batch.update(doc(db, `tenants/${tid}`), { employeeCount: increment(1) });
  return batch;
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-pharmacy-pos',
    firestore: { rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8') },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  db = env.unauthenticatedContext().firestore();
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), 'subscription_plans/free_trial'), {
      name: 'Free Trial', durationDays: 30, priceUSD: 0, maxEmployees: 2, seedVersion: 2,
    }));
});

after(async () => {
  await env.cleanup();
});

describe('create account', () => {
  it('creates the shop, owner account, settings and profile in one commit', async () => {
    await assertSucceeds(registerBatch('shopN', 'ownerN').commit());
  });

  it('a new shop cannot start with a plan', async () => {
    await assertFails(registerBatch('shopN', 'ownerN', {
      subscription: { ...emptySub, status: 'active', expiresAt: future(365) },
    }).commit());
  });

  it('plain-text passwords are rejected', async () => {
    const batch = registerBatch('shopN', 'ownerN');
    batch.set(doc(db, 'users/ownerN'), { tenantId: 'shopN', role: 'owner', email: 'o@x.com', password: '123456', ...hash });
    await assertFails(batch.commit());
  });

  it('an account cannot be moved to another shop', async () => {
    await assertSucceeds(registerBatch('shopN', 'ownerN').commit());
    await assertFails(updateDoc(doc(db, 'users/ownerN'), { tenantId: 'otherShop' }));
    await assertSucceeds(updateDoc(doc(db, 'users/ownerN'), { lastSeenAt: serverTimestamp() }));
  });
});

describe('subscription', () => {
  it('an active shop can create a sale', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial() });
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/sales/s1'), sale));
  });

  it('an expired shop cannot create a sale, product, customer or expense', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    await assertFails(setDoc(doc(db, 'tenants/shopA/sales/s1'), sale));
    await assertFails(setDoc(doc(db, 'tenants/shopA/products/p1'), { name: 'Rice', price: 75, stock: 1 }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/customers/c1'), { name: 'Karim' }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/expenses/e1'), { title: 'Rent', amount: 100 }));
    // …but data stays readable and a payment can be submitted.
    await assertSucceeds(getDoc(doc(db, 'tenants/shopA')));
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/payment_requests/r1'), { status: 'pending', trxId: 'ABC123' }));
  });

  it('a shop can start the free trial once', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: {} });
    await assertSucceeds(trialBatch('shopA', '+8801700000001').commit());
  });

  it('a second trial on the same phone is rejected', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: {} });
    await seedShop('shopB', { phone: '+8801700000001', subscription: {} });
    await assertSucceeds(trialBatch('shopA', '+8801700000001').commit());
    await assertFails(trialBatch('shopB', '+8801700000001').commit());
    await assertFails(trialBatch('shopB', '+8801700000001', { withClaim: false }).commit());
  });

  it('a trial longer than the plan is rejected', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: {} });
    const batch = trialBatch('shopA', '+8801700000001');
    batch.update(doc(db, 'tenants/shopA'), { 'subscription.expiresAt': future(365) });
    await assertFails(batch.commit());
  });

  it('the app cannot give itself a paid plan', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    await assertFails(updateDoc(doc(db, 'tenants/shopA'), {
      subscription: { ...activeTrial(), planId: 'yearly', status: 'active', source: 'manual', expiresAt: future(365) },
    }));
    await assertFails(updateDoc(doc(db, 'tenants/shopA'), { 'subscription.expiresAt': future(365) }));
  });

  it('a manual payment can mark the shop as pending', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: {} });
    await assertSucceeds(updateDoc(doc(db, 'tenants/shopA'), {
      'subscription.status': 'pending_payment',
      updatedAt: serverTimestamp(),
    }));
  });

  it('existing plans cannot be edited from the app', async () => {
    await assertFails(updateDoc(doc(db, 'subscription_plans/free_trial'), { durationDays: 3650 }));
  });

  it('a plan from an older seed (৳ prices) is replaced once with the USD plan', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'subscription_plans/monthly'), { name: 'Monthly', durationMonths: 1, price: 499 }));
    const usd = { name: 'Monthly', durationDays: 30, priceUSD: 1.99, currency: 'USD', seedVersion: 2 };
    await assertFails(setDoc(doc(db, 'subscription_plans/monthly'), { ...usd, priceBDT: 199 }));
    await assertSucceeds(setDoc(doc(db, 'subscription_plans/monthly'), usd));
    await assertFails(setDoc(doc(db, 'subscription_plans/monthly'), { ...usd, priceUSD: 0 }));
  });
});

describe('employee limit', () => {
  it('a trial shop can add a second employee but not a third', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial(), employeeCount: 1 });
    await assertSucceeds(addEmployeeBatch('shopA', 'emp2').commit());
    await assertFails(addEmployeeBatch('shopA', 'emp3').commit());
  });

  it('a paid shop (no limit) can add more', async () => {
    await seedShop('shopA', {
      phone: '+8801700000001',
      subscription: { ...activeTrial(), planId: 'yearly', status: 'active', source: 'manual', maxEmployees: null },
      employeeCount: 5,
    });
    await assertSucceeds(addEmployeeBatch('shopA', 'emp6').commit());
  });

  it('employees cannot be added without bumping the counter', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial() });
    const batch = writeBatch(db);
    batch.set(doc(db, 'users/emp1'), { tenantId: 'shopA', role: 'cashier', email: 'e@x.com', active: true, ...hash });
    batch.set(doc(db, 'tenants/shopA/employees/emp1'), { name: 'emp1', role: 'Cashier', active: true });
    await assertFails(batch.commit());
  });

  it('an expired shop cannot add employees', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    await assertFails(addEmployeeBatch('shopA', 'emp1').commit());
  });
});

describe('legacy migration (old single-shop data)', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      await setDoc(doc(admin, 'employees/old1'), { email: 'admin@minipos.com', role: 'Owner', ...hash });
      await setDoc(doc(admin, 'products/p1'), { name: 'Rice', price: 75, stock: 10 });
    });
  });

  it('the old shop can be copied into tenants/legacy, even with an expired plan', async () => {
    await assertSucceeds(getDoc(doc(db, 'employees/old1')));
    await assertSucceeds(setDoc(doc(db, 'tenants/legacy'), {
      ownerId: 'old1',
      migrating: true,
      employeeCount: 0,
      subscription: { ...activeTrial(), expiresAt: past(5) },
    }));
    await assertSucceeds(setDoc(doc(db, 'tenants/legacy/products/p1'), { name: 'Rice', price: 75, stock: 10 }));
    const batch = writeBatch(db);
    batch.set(doc(db, 'tenants/legacy/employees/old1'), { name: 'Owner', role: 'Owner', active: true });
    batch.set(doc(db, 'users/old1'), { tenantId: 'legacy', role: 'owner', email: 'admin@minipos.com', active: true, ...hash });
    await assertSucceeds(batch.commit());
    await assertSucceeds(updateDoc(doc(db, 'tenants/legacy'), { migrating: false }));
    // Afterwards the normal (expired) rules apply again.
    await assertFails(setDoc(doc(db, 'tenants/legacy/products/p2'), { name: 'Sugar', price: 140, stock: 1 }));
    await assertFails(updateDoc(doc(db, 'tenants/legacy'), { migrating: true }));
  });

  it('other shops cannot use the migrating flag', async () => {
    await assertFails(setDoc(doc(db, 'tenants/shopX'), {
      ownerId: 'x', migrating: true, employeeCount: 0, subscription: emptySub,
    }));
    await assertFails(setDoc(doc(db, 'tenants/legacy'), {
      ownerId: 'nobody', migrating: true, employeeCount: 0, subscription: emptySub,
    }));
  });

  it('old root data stays read-only', async () => {
    await assertFails(setDoc(doc(db, 'products/p9'), { name: 'X', price: 1, stock: 1 }));
  });
});

describe('admin website', () => {
  // admins/{id}.passwordHash = base64url(sha256(key)) (with padding, as the
  // rules' toBase64() writes it); the site sends the key
  // in admin_gate/current with every write.
  const KEY = 'derived-admin-key';
  const sha = (v) => require('crypto').createHash('sha256').update(v).digest('base64').replace(/\+/g, '-').replace(/\//g, '_');
  const asAdmin = (key = KEY) => (batch) =>
    batch.set(doc(db, 'admin_gate/current'), { adminId: 'seed', key, at: serverTimestamp() });

  beforeEach(async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'admins/seed'), {
      email: 'boss@x.com', passwordHash: sha(KEY), passwordSalt: 's', active: true,
    }));
  });

  const adminWrite = async (key, write) => {
    const batch = writeBatch(db);
    write(batch);
    asAdmin(key)(batch);
    return batch.commit();
  };

  it('an admin can set a paid plan, edit plans and app config', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    await assertSucceeds(getDoc(doc(db, 'admins/seed')));
    await assertSucceeds(adminWrite(KEY, (b) => b.update(doc(db, 'tenants/shopA'), {
      subscription: { ...activeTrial(), planId: 'yearly', status: 'active', source: 'manual', expiresAt: future(365) },
    })));
    await assertSucceeds(adminWrite(KEY, (b) => b.update(doc(db, 'subscription_plans/free_trial'), { durationDays: 14 })));
    await assertSucceeds(adminWrite(KEY, (b) => b.set(doc(db, 'app_config/public'), { paymentMode: 'manual' })));
    await assertSucceeds(adminWrite(KEY, (b) => b.set(doc(db, 'tenants/shopA/payment_requests/r1'), { status: 'approved', trxId: 'X' })));
    await assertSucceeds(adminWrite(KEY, (b) => b.set(doc(db, 'users/u9'), { tenantId: 'shopA', role: 'cashier', email: 'c@x.com', active: false })));
  });

  it('a wrong key, a stale gate or a switched-off admin gets no extra rights', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    const paid = { subscription: { ...activeTrial(), planId: 'yearly', status: 'active', expiresAt: future(365) } };
    await assertFails(adminWrite('guess', (b) => b.update(doc(db, 'tenants/shopA'), paid)));
    await assertFails(getDoc(doc(db, 'admin_gate/current')));
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'admin_gate/current'), {
      adminId: 'seed', key: KEY, at: past(1),
    }));
    await assertFails(updateDoc(doc(db, 'tenants/shopA'), paid));
    await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'admins/seed'), { active: false }));
    await assertFails(adminWrite(KEY, (b) => b.update(doc(db, 'tenants/shopA'), paid)));
  });

  it('only the one seed admin can be created without being an admin', async () => {
    await assertFails(setDoc(doc(db, 'admins/someone'), { email: 'me@x.com', passwordHash: 'h', passwordSalt: 's' }));
    await env.withSecurityRulesDisabled((ctx) => require('firebase/firestore').deleteDoc(doc(ctx.firestore(), 'admins/seed')));
    await assertFails(setDoc(doc(db, 'admins/seed'), { email: 'me@x.com', password: 'plain', passwordHash: 'h', passwordSalt: 's' }));
    await assertSucceeds(setDoc(doc(db, 'admins/seed'), { email: 'me@x.com', passwordHash: 'h', passwordSalt: 's' }));
    await assertFails(setDoc(doc(db, 'admins/seed'), { email: 'me2@x.com', passwordHash: 'h', passwordSalt: 's' }));
  });
});

describe('demo seed (lib/demo_seed.dart) — same write order', () => {
  async function seedDemoShop(tid, ownerId, phone, staffIds) {
    // 1. shop + owner account + settings + owner profile
    const setup = writeBatch(db);
    setup.set(doc(db, `tenants/${tid}`), {
      ownerId, shopName: tid, phone, country: 'BD', currency: 'BDT', employeeCount: 0,
      subscription: emptySub, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    setup.set(doc(db, `users/${ownerId}`), {
      tenantId: tid, role: 'owner', name: 'Owner', email: `${ownerId}@minipos.com`, phone, active: true, ...hash,
    });
    setup.set(doc(db, `tenants/${tid}/settings/shop`), { shopName: tid, currencySymbol: '৳' });
    setup.set(doc(db, `tenants/${tid}/employees/${ownerId}`), { name: 'Owner', role: 'Owner', active: true });
    await assertSucceeds(setup.commit());
    // 2. free trial
    await assertSucceeds(trialBatch(tid, phone).commit());
    // 3. staff
    for (const id of staffIds) await assertSucceeds(addEmployeeBatch(tid, id).commit());
    // 4. products, customers, sales, expenses
    const data = writeBatch(db);
    data.set(doc(db, `tenants/${tid}/products/p1`), {
      name: 'Paracetamol 500mg', price: 12, stock: 95, batches: [{ id: 'l1', qty: 95 }], expiryDate: future(20),
    });
    data.set(doc(db, `tenants/${tid}/customers/c1`), { name: 'Karim', totalSpent: 24, totalDue: 0, visits: 1 });
    data.set(doc(db, `tenants/${tid}/sales/s1`), { items: [{ productId: 'p1', qty: 2 }], total: 24, due: 0, paid: 24 });
    data.set(doc(db, `tenants/${tid}/expenses/e1`), { title: 'Rent', amount: 8000 });
    await assertSucceeds(data.commit());
  }

  it('creates two separate shops that pass every rule', async () => {
    await seedDemoShop('miniMart', 'ownerA', '+8801711000001', ['cashierA']);
    await seedDemoShop('shifaPharmacy', 'ownerB', '+8801722000002', []);

    await env.withSecurityRulesDisabled(async (ctx) => {
      const admin = ctx.firestore();
      const a = (await getDoc(doc(admin, 'tenants/miniMart'))).data();
      const b = (await getDoc(doc(admin, 'tenants/shifaPharmacy'))).data();
      if (a.subscription.status !== 'trial' || a.employeeCount !== 1) throw new Error('shop A not set up');
      if (b.subscription.status !== 'trial' || b.employeeCount !== 0) throw new Error('shop B not set up');
      const u = (await getDoc(doc(admin, 'users/cashierA'))).data();
      if (u.tenantId !== 'miniMart') throw new Error('cashier not linked to shop A');
    });
  });
});

describe('free trial: once per phone AND once per email', () => {
  it('a shop with an email must claim both', async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'a@x.com', subscription: {} });
    await assertFails(trialBatch('shopA', '+8801700000001', { email: 'a@x.com', withEmailClaim: false }).commit());
    await assertSucceeds(trialBatch('shopA', '+8801700000001', { email: 'a@x.com' }).commit());
  });

  it('the same email with a different phone is rejected', async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'same@x.com', subscription: {} });
    await seedShop('shopB', { phone: '+8801700000099', email: 'same@x.com', subscription: {} });
    await assertSucceeds(trialBatch('shopA', '+8801700000001', { email: 'same@x.com' }).commit());
    await assertFails(trialBatch('shopB', '+8801700000099', { email: 'same@x.com' }).commit());
    await assertFails(trialBatch('shopB', '+8801700000099', { email: 'same@x.com', withEmailClaim: false }).commit());
  });

  it('the same phone with a different email is rejected', async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'a@x.com', subscription: {} });
    await seedShop('shopB', { phone: '+8801700000001', email: 'b@x.com', subscription: {} });
    await assertSucceeds(trialBatch('shopA', '+8801700000001', { email: 'a@x.com' }).commit());
    await assertFails(trialBatch('shopB', '+8801700000001', { email: 'b@x.com' }).commit());
  });

  it("nobody can claim another shop's email or phone", async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'a@x.com', subscription: {} });
    await seedShop('mallory', { phone: '+8801799999999', email: 'm@x.com', subscription: {} });
    await assertFails(setDoc(doc(db, 'trial_claims/a@x.com'), { tenantId: 'mallory', claimedAt: serverTimestamp() }));
    await assertFails(setDoc(doc(db, 'trial_claims/+8801700000001'), { tenantId: 'mallory', claimedAt: serverTimestamp() }));
  });
});

describe('after the free trial: paying for a plan', () => {
  const KEY = 'derived-admin-key';
  const sha = (v) => require('crypto').createHash('sha256').update(v).digest('base64').replace(/\+/g, '-').replace(/\//g, '_');
  const adminWrite = (write) => {
    const batch = writeBatch(db);
    write(batch);
    batch.set(doc(db, 'admin_gate/current'), { adminId: 'seed', key: KEY, at: serverTimestamp() });
    return batch.commit();
  };

  beforeEach(async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'admins/seed'), {
      email: 'boss@x.com', passwordHash: sha(KEY), passwordSalt: 's', active: true,
    }));
  });

  it('expired trial → payment submitted → admin activates a paid plan → shop can sell', async () => {
    const trialEnded = { ...activeTrial(), expiresAt: past(1) };
    await seedShop('shopA', { phone: '+8801700000001', email: 'a@x.com', subscription: trialEnded });
    await assertFails(setDoc(doc(db, 'tenants/shopA/sales/s1'), sale)); // read-only

    // The app: payment request + "pending".
    const pay = writeBatch(db);
    pay.set(doc(db, 'tenants/shopA/payment_requests/r1'), {
      planId: 'yearly', amount: 17.99, currency: 'USD', method: 'bkash', senderNumber: '017', trxId: 'TRX1', status: 'pending',
    });
    pay.update(doc(db, 'tenants/shopA'), { 'subscription.status': 'pending_payment', updatedAt: serverTimestamp() });
    await assertSucceeds(pay.commit());

    // A trial can't be restarted.
    await assertFails(trialBatch('shopA', '+8801700000001', { email: 'a@x.com' }).commit());

    // Admin approves: paid plan, trialStartedAt kept, request approved.
    await assertSucceeds(adminWrite((b) => {
      b.update(doc(db, 'tenants/shopA'), {
        subscription: {
          planId: 'yearly', planName: 'Yearly', status: 'active', startedAt: Timestamp.now(), expiresAt: future(365),
          maxEmployees: null, trialStartedAt: trialEnded.trialStartedAt, source: 'manual', playPurchaseToken: null,
        },
      });
      b.update(doc(db, 'tenants/shopA/payment_requests/r1'), { status: 'approved' });
    }));

    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/sales/s1'), sale));
    await assertSucceeds(addEmployeeBatch('shopA', 'emp1').commit()); // no trial limit any more
    await assertSucceeds(addEmployeeBatch('shopA', 'emp2').commit());
    await assertSucceeds(addEmployeeBatch('shopA', 'emp3').commit());
  });

  it('a payment can be submitted while the trial is still running', async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'a@x.com', subscription: activeTrial() });
    await assertSucceeds(updateDoc(doc(db, 'tenants/shopA'), { 'subscription.status': 'pending_payment' }));
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/sales/s1'), sale)); // still usable until expiry
  });

  it('only an admin can delete a trial claim (to give a trial again)', async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'a@x.com', subscription: {} });
    await assertSucceeds(trialBatch('shopA', '+8801700000001', { email: 'a@x.com' }).commit());
    const { deleteDoc } = require('firebase/firestore');
    await assertFails(deleteDoc(doc(db, 'trial_claims/+8801700000001')));
    await assertSucceeds(adminWrite((b) => {
      b.delete(doc(db, 'trial_claims/+8801700000001'));
      b.delete(doc(db, 'trial_claims/a@x.com'));
    }));
  });
});

describe('shop settings ↔ shop doc (what the admin site shows)', () => {
  const settingsSave = (tid) => {
    const batch = writeBatch(db);
    batch.set(doc(db, `tenants/${tid}/settings/shop`), { shopName: 'Rahim Store', businessType: 'Small pharmacy' }, { merge: true });
    batch.update(doc(db, `tenants/${tid}`), {
      shopName: 'Rahim Store', ownerName: 'Rahim', address: 'Dhaka', businessType: 'Small pharmacy', updatedAt: serverTimestamp(),
    });
    return batch;
  };

  it('saving Shop settings also updates the shop name and type on the shop doc', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial() });
    await assertSucceeds(settingsSave('shopA').commit());
  });

  it('a new shop (no plan yet) can save settings too', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: {} });
    await assertSucceeds(settingsSave('shopA').commit());
  });

  it('the profile sync can fix the shop doc even when the plan expired', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    await assertSucceeds(updateDoc(doc(db, 'tenants/shopA'), { shopName: 'Rahim Store', updatedAt: serverTimestamp() }));
    // …but not the plan.
    await assertFails(updateDoc(doc(db, 'tenants/shopA'), { shopName: 'X', 'subscription.expiresAt': future(30) }));
  });

  it('a shop whose email has capitals can still start its trial', async () => {
    await seedShop('shopA', { phone: '+8801700000001', email: 'Owner@Shop.com', subscription: {} });
    const batch = writeBatch(db);
    batch.set(doc(db, 'trial_claims/+8801700000001'), { tenantId: 'shopA', claimedAt: serverTimestamp() });
    batch.set(doc(db, 'trial_claims/owner@shop.com'), { tenantId: 'shopA', claimedAt: serverTimestamp() });
    batch.update(doc(db, 'tenants/shopA'), {
      subscription: {
        planId: 'free_trial', planName: 'Free Trial', status: 'trial', startedAt: serverTimestamp(), expiresAt: future(30),
        maxEmployees: 2, trialStartedAt: serverTimestamp(), source: 'trial', playPurchaseToken: null,
      },
      updatedAt: serverTimestamp(),
    });
    await assertSucceeds(batch.commit());
  });
});

describe('regression: new account → Start free trial', () => {
  it('a shop made by Create account (phone + email) can start its trial', async () => {
    // Exactly what Create account writes (AccountRepository.createShop).
    const reg = writeBatch(db);
    reg.set(doc(db, 'tenants/9xy'), {
      ownerId: 'u1', shopName: '', ownerName: 'Mobile Test', phone: '+8801568175243', email: 'mobiletest@minishop.com',
      address: 'Dhaka', businessType: 'Grocery / mini shop', country: 'BD', currency: 'BDT', employeeCount: 0,
      subscription: emptySub, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    reg.set(doc(db, 'users/u1'), {
      tenantId: '9xy', role: 'owner', name: 'Mobile Test', email: 'mobiletest@minishop.com', phone: '+8801568175243',
      active: true, ...hash,
    });
    reg.set(doc(db, 'tenants/9xy/settings/shop'), { ownerName: 'Mobile Test' }, { merge: true });
    reg.set(doc(db, 'tenants/9xy/employees/u1'), { name: 'Mobile Test', role: 'Owner', active: true });
    await assertSucceeds(reg.commit());

    // Exactly what Start free trial writes (SubscriptionRepository.startTrial).
    await assertSucceeds(getDoc(doc(db, 'trial_claims/+8801568175243')));
    await assertSucceeds(getDoc(doc(db, 'trial_claims/mobiletest@minishop.com')));
    await assertSucceeds(trialBatch('9xy', '+8801568175243', { email: 'mobiletest@minishop.com' }).commit());
  });
});

describe('subscription currency (picked in the admin site)', () => {
  it('a plan with the new currency-neutral price can be seeded; one with no price cannot', async () => {
    await assertSucceeds(setDoc(doc(db, 'subscription_plans/monthly'), {
      name: 'Monthly', durationDays: 30, price: 199, seedVersion: 2,
    }));
    await assertFails(setDoc(doc(db, 'subscription_plans/weekly'), { name: 'Weekly', durationDays: 7, seedVersion: 2 }));
  });

  it('the app can only create app_config once; the currency is then admin-only', async () => {
    await assertSucceeds(setDoc(doc(db, 'app_config/public'), {
      paymentMode: 'manual', subscriptionCurrency: { code: 'USD', symbol: '$' },
    }));
    await assertFails(updateDoc(doc(db, 'app_config/public'), { subscriptionCurrency: { code: 'BDT', symbol: '৳' } }));
  });
});

describe('payment methods, held sales, damage & waste', () => {
  const method = { name: 'bKash', type: 'mobile', details: '017', active: true, sortOrder: 3 };
  const held = { label: 'Table 3', lines: [{ productId: 'p1', name: 'Tea', qty: 2, price: 15 }], total: 30 };
  const loss = { productId: 'p1', productName: 'Milk', unit: 'ltr', qty: 2, unitCost: 80, value: 160, reason: 'damaged' };

  it('an active shop can manage payment methods, hold carts and record losses with the stock change', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial() });
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'tenants/shopA/products/p1'), { name: 'Milk', price: 95, stock: 10 }));

    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/payment_methods/cash'), { ...method, name: 'Cash', type: 'cash' }));
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/payment_methods/m1'), method));
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/held_sales/h1'), held));
    await assertSucceeds(updateDoc(doc(db, 'tenants/shopA/held_sales/h1'), { label: 'Table 4' }));

    const batch = writeBatch(db);
    batch.set(doc(db, 'tenants/shopA/stock_losses/l1'), loss);
    batch.update(doc(db, 'tenants/shopA/products/p1'), { stock: increment(-2) });
    await assertSucceeds(batch.commit());

    // A sale paid two ways.
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/sales/s2'), {
      ...sale, paymentMethod: 'cash',
      tenders: [{ methodId: 'cash', name: 'Cash', type: 'cash', amount: 10 }, { methodId: 'm1', name: 'bKash', type: 'mobile', amount: 5 }],
    }));
  });

  it('bad shapes are rejected and losses cannot be edited', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial() });
    await assertFails(setDoc(doc(db, 'tenants/shopA/payment_methods/m1'), { ...method, name: '' }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/payment_methods/m1'), { ...method, type: 'credit' }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/held_sales/h1'), { ...held, lines: [] }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/held_sales/h1'), { ...held, tenders: 'cash' }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/held_sales/h1'), { ...held, payLater: 'yes' }));
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/held_sales/h1'), {
      ...held, payLater: true, tenders: [{ methodId: 'cash', name: 'Cash', amount: 50 }, { methodId: 'm1', name: 'bKash', amount: null }],
    }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/stock_losses/l1'), { ...loss, qty: 0 }));
    await assertFails(setDoc(doc(db, 'tenants/shopA/stock_losses/l1'), { ...loss, reason: 'gift' }));
    await assertSucceeds(setDoc(doc(db, 'tenants/shopA/stock_losses/l1'), loss));
    await assertFails(updateDoc(doc(db, 'tenants/shopA/stock_losses/l1'), { qty: 1 }));
  });

  it('an expired shop is read-only for all three', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1) } });
    await assertFails(setDoc(doc(db, 'tenants/shopA/payment_methods/m1'), method));
    await assertFails(setDoc(doc(db, 'tenants/shopA/held_sales/h1'), held));
    await assertFails(setDoc(doc(db, 'tenants/shopA/stock_losses/l1'), loss));
    await assertSucceeds(getDoc(doc(db, 'tenants/shopA/held_sales/h1')));
  });
});

describe('subscription history', () => {
  it('the app can read Play history but never write it; payment requests stay readable', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: activeTrial() });
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'tenants/shopA/subscription_history/h_active_1'), { source: 'play', status: 'active' }));
    await assertSucceeds(getDoc(doc(db, 'tenants/shopA/subscription_history/h_active_1')));
    await assertFails(setDoc(doc(db, 'tenants/shopA/subscription_history/fake'), { source: 'play', status: 'active' }));
    await assertFails(updateDoc(doc(db, 'tenants/shopA/subscription_history/h_active_1'), { status: 'refunded' }));
    await assertFails(deleteDoc(doc(db, 'tenants/shopA/subscription_history/h_active_1')));
    await assertSucceeds(getDoc(doc(db, 'tenants/shopA/payment_requests/any')));
  });

  it('marking a payment pending changes only the status — it never extends the plan', async () => {
    await seedShop('shopA', { phone: '+8801700000001', subscription: { ...activeTrial(), expiresAt: past(1), status: 'expired' } });
    await assertFails(updateDoc(doc(db, 'tenants/shopA'), {
      'subscription.status': 'pending_payment',
      'subscription.expiresAt': Timestamp.fromMillis(Date.now() + 30 * 86400000),
    }));
    await assertSucceeds(updateDoc(doc(db, 'tenants/shopA'), { 'subscription.status': 'pending_payment' }));
    // Still read-only while pending.
    await assertFails(setDoc(doc(db, 'tenants/shopA/products/p9'), { name: 'Tea', price: 10, stock: 1 }));
  });
});
