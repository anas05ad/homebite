# HomeBite architecture

## Layers

```
UI (features/*/…_screen.dart, widgets)
   │  watches providers, calls controllers
   ▼
State (Riverpod: Notifier / StreamProvider in features/*/…_controller.dart, …_providers.dart)
   │  depends only on the interfaces
   ▼
Repositories (data/repositories/repositories.dart)
   ├── mock/      MockDatabase (in memory + SharedPreferences), seed data, simulator
   └── firebase/  Firestore, Firebase Auth, Storage, Cloud Functions
   ▼
Models (data/models) — plain Dart, toMap/fromMap shared by both backends
```

`data/backend.dart` builds one `Backend` (all repositories) at startup and `main.dart` injects it with `ProviderScope(overrides: …)`. Nothing in `features/` imports Firebase, so the backend can be swapped without touching screens.

Pure rules live in `data/services/order_pricing.dart` (Dart) and `firebase/functions/pricing.js` (server). Both are unit tested.

## Money

All amounts are **integers in fils** (1 JOD = 1000 fils) to avoid floating point errors. `Money.format(4500)` → `4.50 د.أ`.

## Navigation

`core/routing/app_router.dart`

- `/splash → /onboarding → /location → /login` on first launch.
- `StatefulShellRoute.indexedStack` keeps each tab's state: `/home`, `/discover`, `/orders`, `/favorites`, `/account`.
- Full-screen routes: `/business/:id`, `/product/:id`, `/cart`, `/checkout`, `/order/:id`, `/order-success/:id`, `/seller…`, `/admin`.
- The redirect waits for the saved session, then:
  - protected routes (`checkout`, `order`, `addresses`, `notifications`, `seller`, `admin`, `profile`) → `/login?from=…`
  - signed-in users without a name → `/complete-profile`
  - non-admins can't open `/admin`.

## Firestore data model

| Collection | Key fields | Notes |
|---|---|---|
| `users/{uid}` | name, phone, email, photoUrl, roles[], fcmTokens[] | roles can't be changed by the client |
| `businesses/{b-uid}` | ownerId, name, status (pending/approved/rejected/suspended), isAcceptingOrders, categoryIds[], deliveryAreas[], hours[], minOrderFils, deliveryFeeFils?, rating, reviewCount, ordersCount, verificationDocs[] | one kitchen per seller |
| `products/{id}` | businessId, name, priceFils, availableQty, isAvailable, optionGroups[], addons[], rating, soldCount | |
| `categories/{id}` | name, image, order | |
| `orders/{id}` | code, customerId, businessId, businessOwnerId, items[] (price snapshot), subtotalFils, deliveryFeeFils, discountFils, totalFils, address (snapshot), status, statusHistory[], createdAt, updatedAt | created only by `placeOrder` |
| `reviews/{orderId}` | businessId, productIds[], customerId, rating 1–5, comment | one per delivered order |
| `addresses/{id}` | userId, label, area, street, building, lat, lng | |
| `favorites/{uid}` | businesses[], products[] | |
| `notifications/{id}` | userId, title, body, orderId, forSeller, read | written by functions |
| `promotions/{id}` | code, type (percent/fixed/freeDelivery), value, minSubtotalFils, active | |
| `settings/platform` | defaultDeliveryFeeFils, freeDeliveryOverFils | admin only |
| `counters/orders` | value | server only |

Relationships: an order references its customer (`customerId`), kitchen (`businessId`, `businessOwnerId`) and products (`items[].productId`, `productIds[]`). Products reference their kitchen (`businessId`); a kitchen references its owner (`ownerId`).

## Order lifecycle

```
pending ──accept──▶ accepted ──▶ preparing ──▶ readyForPickup ──▶ onTheWay ──▶ delivered
   │                   │             │               │                 │
   └──────────────── cancelled (seller reason / customer while pending) ┘
```

- `placeOrder` (callable function): checks the kitchen (approved, accepting, delivers to the area), rebuilds every line from live product data (stock, options, add-ons), checks the minimum order, applies the delivery fee and promo code, decrements stock, writes the order with a price snapshot, all in one transaction.
- Sellers move an order one step at a time (`OrderStatusX.next`), enforced in both the app and the security rules.
- `onOrderUpdated`: restocks on cancel, notifies the customer or seller.
- `onReviewCreated`: updates kitchen and product ratings, marks the order as reviewed.

## Mock backend

`MockDatabase` mirrors the collections in memory and persists them as JSON in SharedPreferences. `watch()` re-emits a query after every `commit()`, which gives the same live-updating behavior as Firestore snapshots. `MockOrderSimulator` advances orders of the seeded demo kitchens (owner id `seed-*`) so live tracking can be tried on one device.
