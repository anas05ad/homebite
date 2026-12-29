'use strict';

/**
 * Pure pricing rules, mirrored from lib/data/services/order_pricing.dart.
 * All amounts are integers in fils (1 JOD = 1000 fils).
 */

class OrderError extends Error {
  constructor(message, code = 'failed-precondition') {
    super(message);
    this.code = code;
  }
}

function formatJod(fils) {
  const d = Math.floor(fils / 1000);
  const r = fils % 1000;
  const dec = r % 10 === 0 ? String(r / 10).padStart(2, '0') : String(r).padStart(3, '0');
  return `${d}.${dec} د.أ`;
}

function checkBusiness(business, address) {
  if (!business || business.status !== 'approved') {
    throw new OrderError('هاد المطبخ مش متاح حالياً.');
  }
  if (business.isAcceptingOrders === false) {
    throw new OrderError(`${business.name} موقفين استقبال الطلبات هلأ، جرّب بعدين.`);
  }
  const areas = business.deliveryAreas || [];
  if (areas.length > 0 && !areas.includes(address.area) && business.area !== address.area) {
    throw new OrderError(`${business.name} ما بوصّل لـ ${address.area} حالياً.`);
  }
}

/**
 * @param {object} business
 * @param {Array<{productId:string, quantity:number, choices?:Object<string,string>, addonIds?:string[], note?:string}>} lines
 * @param {Object<string, object>} products live product docs by id
 */
function snapshotItems(business, lines, products) {
  if (!Array.isArray(lines) || lines.length === 0) throw new OrderError('سلتك فاضية', 'invalid-argument');

  const needed = {};
  for (const l of lines) {
    if (!Number.isInteger(l.quantity) || l.quantity < 1 || l.quantity > 99) {
      throw new OrderError('كمية غير صحيحة', 'invalid-argument');
    }
    needed[l.productId] = (needed[l.productId] || 0) + l.quantity;
  }

  const problems = [];
  for (const [id, qty] of Object.entries(needed)) {
    const p = products[id];
    if (!p || p.businessId !== business.id) {
      throw new OrderError('كل الطلب لازم يكون من نفس المطبخ.', 'invalid-argument');
    }
    if (p.isAvailable === false || (p.availableQty || 0) <= 0) problems.push(`«${p.name}» خلص هلأ`);
    else if (qty > p.availableQty) problems.push(`باقي ${p.availableQty} بس من «${p.name}»`);
  }
  if (problems.length) throw new OrderError(problems.join('\n'));

  return lines.map((l) => {
    const p = products[l.productId];
    let unit = p.priceFils;
    const optionNames = [];
    for (const [title, choiceId] of Object.entries(l.choices || {})) {
      const group = (p.optionGroups || []).find((g) => g.title === title);
      const choice = group && (group.choices || []).find((c) => c.id === choiceId);
      if (!choice) throw new OrderError(`تغيّرت خيارات «${p.name}»، احذفه من السلة وضيفه من جديد.`);
      unit += choice.priceDelta || 0;
      optionNames.push(`${group.title}: ${choice.name}`);
    }
    const addonNames = [];
    for (const addonId of l.addonIds || []) {
      const a = (p.addons || []).find((x) => x.id === addonId);
      if (!a) throw new OrderError(`إضافة ما عادت متوفرة لـ «${p.name}».`);
      unit += a.price || 0;
      addonNames.push(a.name);
    }
    if (addonNames.length) optionNames.push(`إضافات: ${addonNames.join('، ')}`);
    return {
      productId: p.id,
      name: p.name,
      image: p.image || '',
      unitPriceFils: unit,
      quantity: l.quantity,
      optionsSummary: optionNames.join(' • '),
      note: String(l.note || '').slice(0, 200),
    };
  });
}

function deliveryFee(business, settings, subtotal) {
  const free = settings && settings.freeDeliveryOverFils;
  if (free != null && subtotal >= free) return 0;
  if (business.deliveryFeeFils != null) return business.deliveryFeeFils;
  return (settings && settings.defaultDeliveryFeeFils) || 1500;
}

function promoDiscount(promo, subtotal, fee, businessId) {
  if (!promo || promo.active === false) throw new OrderError('الكود منتهي');
  if (promo.businessId && promo.businessId !== businessId) throw new OrderError('هاد الكود مش لهاد المطبخ');
  if (subtotal < (promo.minSubtotalFils || 0)) {
    throw new OrderError(`الكود بشتغل للطلبات فوق ${formatJod(promo.minSubtotalFils)}`);
  }
  let d = 0;
  if (promo.type === 'percent') d = Math.round((subtotal * promo.value) / 100);
  else if (promo.type === 'fixed') d = promo.value;
  else if (promo.type === 'freeDelivery') d = fee;
  if (promo.maxDiscountFils != null && d > promo.maxDiscountFils) d = promo.maxDiscountFils;
  return Math.min(d, subtotal + fee);
}

function distanceKm(lat1, lng1, lat2, lng2) {
  const rad = (d) => (d * Math.PI) / 180;
  const dLat = rad(lat2 - lat1);
  const dLng = rad(lng2 - lng1);
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 6371 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function estimatedMinutes(business, address) {
  const km = distanceKm(address.lat || 0, address.lng || 0, business.lat || 0, business.lng || 0);
  return (business.prepMinutes || 45) + Math.round(8 + km * 2.6);
}

module.exports = { OrderError, formatJod, checkBusiness, snapshotItems, deliveryFee, promoDiscount, estimatedMinutes };
