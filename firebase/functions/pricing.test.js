'use strict';

const test = require('node:test');
const assert = require('node:assert');
const p = require('./pricing');

const business = {
  id: 'b1', name: 'مطبخ أم خالد', status: 'approved', isAcceptingOrders: true,
  area: 'خلدا', deliveryAreas: ['خلدا', 'تلاع العلي'], minOrderFils: 4000, lat: 31.99, lng: 35.84, prepMinutes: 50,
};
const products = {
  p1: {
    id: 'p1', businessId: 'b1', name: 'مقلوبة', priceFils: 4500, availableQty: 3, isAvailable: true,
    optionGroups: [{ title: 'الحجم', choices: [{ id: 's', name: 'فردي', priceDelta: 0 }, { id: 'f', name: 'عائلي', priceDelta: 11500 }] }],
    addons: [{ id: 'a1', name: 'لبن', price: 750 }],
  },
  p2: { id: 'p2', businessId: 'b2', name: 'بقلاوة', priceFils: 6000, availableQty: 5 },
};

test('snapshots price from live product, options and addons', () => {
  const items = p.snapshotItems(business, [{ productId: 'p1', quantity: 2, choices: { 'الحجم': 'f' }, addonIds: ['a1'] }], products);
  assert.strictEqual(items[0].unitPriceFils, 4500 + 11500 + 750);
  assert.match(items[0].optionsSummary, /عائلي/);
});

test('rejects quantities above stock', () => {
  assert.throws(() => p.snapshotItems(business, [{ productId: 'p1', quantity: 4 }], products), /باقي 3/);
});

test('rejects products from another kitchen', () => {
  assert.throws(() => p.snapshotItems(business, [{ productId: 'p2', quantity: 1 }], products), /نفس المطبخ/);
});

test('paused kitchens and out-of-area addresses are refused', () => {
  assert.throws(() => p.checkBusiness({ ...business, isAcceptingOrders: false }, { area: 'خلدا' }), /موقفين/);
  assert.throws(() => p.checkBusiness(business, { area: 'إربد' }), /ما بوصّل/);
});

test('delivery fee and promotions', () => {
  assert.strictEqual(p.deliveryFee(business, { defaultDeliveryFeeFils: 1500 }, 5000), 1500);
  assert.strictEqual(p.deliveryFee(business, { defaultDeliveryFeeFils: 1500, freeDeliveryOverFils: 5000 }, 5000), 0);
  assert.strictEqual(p.promoDiscount({ type: 'percent', value: 10, maxDiscountFils: 3000 }, 50000, 1500, 'b1'), 3000);
  assert.throws(() => p.promoDiscount({ type: 'fixed', value: 2000, minSubtotalFils: 12000 }, 9000, 1500, 'b1'), /فوق 12.00/);
});
