'use strict';

const { setGlobalOptions } = require('firebase-functions/v2');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

const pricing = require('./pricing');

initializeApp();
const db = getFirestore();
setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });

const STATUS_LABEL = {
  pending: 'بانتظار الموافقة',
  accepted: 'تم قبول الطلب',
  preparing: 'قيد التحضير',
  readyForPickup: 'جاهز للاستلام',
  onTheWay: 'بالطريق إلك',
  delivered: 'توصّل',
  cancelled: 'ملغي',
};
const STATUS_MESSAGE = {
  accepted: 'المطبخ وافق على طلبك وراح يبلشوا فيه قريب.',
  preparing: 'أكلك عالنار هلأ، وبتحضّر بكل محبة.',
  readyForPickup: 'طلبك جاهز وبستنى المندوب يستلمه.',
  onTheWay: 'المندوب طالع لعندك، جهّز حالك!',
  delivered: 'صحتين وعافية! نتمنى يكون عجبك الأكل.',
};

/** Writes an in-app notification and sends a push to the user's devices. */
async function notify(userId, title, body, { orderId = null, forSeller = false } = {}) {
  if (!userId) return;
  await db.collection('notifications').add({
    userId,
    title,
    body,
    orderId,
    forSeller,
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
  const user = await db.doc(`users/${userId}`).get();
  const tokens = (user.exists && user.data().fcmTokens) || [];
  if (!tokens.length) return;
  const res = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: { orderId: orderId || '', forSeller: String(forSeller) },
  });
  // Drop tokens that are no longer valid.
  const stale = res.responses
    .map((r, i) => (!r.success && r.error && r.error.code === 'messaging/registration-token-not-registered' ? tokens[i] : null))
    .filter(Boolean);
  if (stale.length) await user.ref.update({ fcmTokens: FieldValue.arrayRemove(...stale) });
}

/**
 * Places an order atomically: re-checks availability (rule 7), decrements
 * stock, snapshots prices (rule 8) and enforces one kitchen per order (rule 4).
 */
exports.placeOrder = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'لازم تسجّل دخول قبل ما تطلب.');
  const uid = request.auth.uid;
  const data = request.data || {};
  const address = data.address;
  if (!data.businessId || !address || !address.area) {
    throw new HttpsError('invalid-argument', 'معلومات الطلب ناقصة.');
  }
  if (!/^\+9627[789]\d{7}$/.test(String(data.customerPhone || ''))) {
    throw new HttpsError('invalid-argument', 'رقم الموبايل مش صحيح.');
  }

  try {
    const orderId = await db.runTransaction(async (tx) => {
      const userRef = db.doc(`users/${uid}`);
      const bizRef = db.doc(`businesses/${data.businessId}`);
      const counterRef = db.doc('counters/orders');
      const settingsRef = db.doc('settings/platform');
      const productIds = [...new Set((data.items || []).map((i) => String(i.productId)))];
      if (!productIds.length || productIds.length > 50) throw new pricing.OrderError('سلتك فاضية', 'invalid-argument');
      const productRefs = productIds.map((id) => db.doc(`products/${id}`));

      const [userSnap, bizSnap, counterSnap, settingsSnap, ...productSnaps] = await tx.getAll(
        userRef, bizRef, counterRef, settingsRef, ...productRefs,
      );
      const user = userSnap.data() || {};
      const business = bizSnap.exists ? { ...bizSnap.data(), id: bizSnap.id } : null;
      pricing.checkBusiness(business, address);

      const products = {};
      productSnaps.forEach((s) => {
        if (s.exists) products[s.id] = { ...s.data(), id: s.id };
      });
      const items = pricing.snapshotItems(business, data.items, products);
      const subtotal = items.reduce((s, i) => s + i.unitPriceFils * i.quantity, 0);
      if (subtotal < (business.minOrderFils || 0)) {
        throw new pricing.OrderError(`الحد الأدنى للطلب من ${business.name} هو ${pricing.formatJod(business.minOrderFils)}`);
      }
      const settings = settingsSnap.exists ? settingsSnap.data() : {};
      const fee = pricing.deliveryFee(business, settings, subtotal);

      let discount = 0;
      let promoCode = null;
      if (data.promoCode) {
        const q = await tx.get(
          db.collection('promotions').where('code', '==', String(data.promoCode).toUpperCase()).limit(1),
        );
        if (q.empty) throw new pricing.OrderError('كود الخصم مش موجود.');
        const promo = q.docs[0].data();
        discount = pricing.promoDiscount(promo, subtotal, fee, business.id);
        promoCode = promo.code;
      }

      // Reserve stock.
      const qtyByProduct = {};
      items.forEach((i) => { qtyByProduct[i.productId] = (qtyByProduct[i.productId] || 0) + i.quantity; });
      for (const [id, qty] of Object.entries(qtyByProduct)) {
        tx.update(db.doc(`products/${id}`), {
          availableQty: FieldValue.increment(-qty),
          soldCount: FieldValue.increment(qty),
        });
      }

      const number = ((counterSnap.exists && counterSnap.data().value) || 1040) + 1;
      tx.set(counterRef, { value: number }, { merge: true });

      const now = new Date();
      const ref = db.collection('orders').doc();
      tx.set(ref, {
        id: ref.id,
        code: `HB-${number}`,
        customerId: uid,
        customerName: user.name || '',
        customerPhone: data.customerPhone,
        businessId: business.id,
        businessOwnerId: business.ownerId,
        businessName: business.name,
        businessLogo: business.logo || '',
        businessPhone: business.phone || '',
        items,
        productIds: Object.keys(qtyByProduct),
        subtotalFils: subtotal,
        deliveryFeeFils: fee,
        discountFils: discount,
        totalFils: subtotal + fee - discount,
        promoCode,
        address: {
          id: String(address.id || ''),
          label: String(address.label || ''),
          area: String(address.area),
          street: String(address.street || ''),
          building: String(address.building || ''),
          floor: String(address.floor || ''),
          details: String(address.details || ''),
          lat: Number(address.lat) || 0,
          lng: Number(address.lng) || 0,
        },
        deliveryNotes: String(data.deliveryNotes || '').slice(0, 300),
        paymentMethod: data.paymentMethod === 'online' ? 'online' : 'cash',
        status: 'pending',
        statusHistory: [{ status: 'pending', at: now, note: null }],
        estimatedMinutes: pricing.estimatedMinutes(business, address),
        cancelReason: null,
        reviewed: false,
        createdAt: now,
        updatedAt: now,
      });
      tx.update(bizRef, { ordersCount: FieldValue.increment(1) });
      return ref.id;
    });
    return { orderId };
  } catch (e) {
    if (e instanceof pricing.OrderError) throw new HttpsError(e.code, e.message);
    throw e;
  }
});

exports.onOrderCreated = onDocumentCreated('orders/{orderId}', async (event) => {
  const o = event.data.data();
  await Promise.all([
    notify(o.businessOwnerId, `طلب جديد ${o.code}`, `${o.customerName} طلب ${o.items.length} أصناف`, {
      orderId: o.id,
      forSeller: true,
    }),
    notify(o.customerId, `وصلنا طلبك ${o.code}`, `بعتناه لـ ${o.businessName} وبنستنى موافقتهم.`, { orderId: o.id }),
  ]);
});

exports.onOrderUpdated = onDocumentUpdated('orders/{orderId}', async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status === after.status) return;

  if (after.status === 'cancelled') {
    // Put the reserved quantities back.
    const batch = db.batch();
    const qty = {};
    (after.items || []).forEach((i) => { qty[i.productId] = (qty[i.productId] || 0) + i.quantity; });
    for (const [id, q] of Object.entries(qty)) {
      batch.set(db.doc(`products/${id}`), {
        availableQty: FieldValue.increment(q),
        soldCount: FieldValue.increment(-q),
      }, { merge: true });
    }
    await batch.commit();
    if (after.cancelledBy === 'customer') {
      await notify(after.businessOwnerId, `الزبون لغى الطلب ${after.code}`, after.cancelReason || '', {
        orderId: after.id,
        forSeller: true,
      });
    } else {
      await notify(after.customerId, `انلغى طلبك ${after.code}`, `المطبخ اعتذر عن الطلب: ${after.cancelReason || ''}`, {
        orderId: after.id,
      });
    }
    return;
  }

  await notify(after.customerId, `${STATUS_LABEL[after.status]} • ${after.code}`, STATUS_MESSAGE[after.status] || '', {
    orderId: after.id,
  });
});

/** Aggregates ratings and marks the order as reviewed. */
exports.onReviewCreated = onDocumentCreated('reviews/{reviewId}', async (event) => {
  const r = event.data.data();
  await db.runTransaction(async (tx) => {
    const bizRef = db.doc(`businesses/${r.businessId}`);
    const productRefs = (r.productIds || []).map((id) => db.doc(`products/${id}`));
    const [bizSnap, ...productSnaps] = await tx.getAll(bizRef, ...productRefs);
    const avg = (rating, count) => ((rating || 0) * (count || 0) + r.rating) / ((count || 0) + 1);
    if (bizSnap.exists) {
      const b = bizSnap.data();
      tx.update(bizRef, { rating: avg(b.rating, b.reviewCount), reviewCount: FieldValue.increment(1) });
    }
    productSnaps.forEach((s) => {
      if (!s.exists) return;
      const p = s.data();
      tx.update(s.ref, { rating: avg(p.rating, p.reviewCount), reviewCount: FieldValue.increment(1) });
    });
    tx.update(db.doc(`orders/${r.orderId}`), { reviewed: true });
  });
});

/** Tells sellers when the admin approves or rejects their kitchen. */
exports.onBusinessUpdated = onDocumentUpdated('businesses/{businessId}', async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status === after.status) return;
  if (after.status === 'approved') {
    await notify(after.ownerId, 'مبروك! انقبل مطبخك 🎉', `${after.name} صار ظاهر للزبائن وبتقدر تستقبل طلبات.`, {
      forSeller: true,
    });
  } else if (after.status === 'rejected') {
    await notify(after.ownerId, 'طلب التسجيل بحاجة تعديل', after.rejectionReason || '', { forSeller: true });
  } else if (after.status === 'pending') {
    const admins = await db.collection('users').where('roles', 'array-contains', 'admin').get();
    await Promise.all(admins.docs.map((a) => notify(a.id, 'طلب تسجيل مطبخ جديد', `${after.name} بستنى المراجعة`)));
  }
});

exports.onBusinessCreated = onDocumentCreated('businesses/{businessId}', async (event) => {
  const b = event.data.data();
  const admins = await db.collection('users').where('roles', 'array-contains', 'admin').get();
  await Promise.all(admins.docs.map((a) => notify(a.id, 'طلب تسجيل مطبخ جديد', `${b.name} من ${b.area} بستنى المراجعة`)));
});
