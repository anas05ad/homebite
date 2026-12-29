# هوم بايت · HomeBite

**أكل بيتي معمول بمحبة، من أهل البلد لأهل البلد.**

A Flutter marketplace that connects customers in Jordan with home cooks and small family kitchens. Arabic (Jordanian dialect), right-to-left, prices in JOD.

- **Customer app:** onboarding, phone/OTP login, home, search, kitchen pages, product options, cart, checkout, live order tracking, reviews, favorites, addresses, notifications.
- **Seller dashboard:** register a kitchen, manage the menu, accept and move orders, pause orders, sales numbers.
- **Admin dashboard:** approve or reject kitchens, suspend kitchens, set delivery fees.

The app runs **out of the box with built-in demo data** (no Firebase needed). The Firebase backend is fully written and switches on with one line once you connect your project.

---

## 1. Run it in Android Studio

### What you need (once)

| Tool | Version |
|---|---|
| Flutter SDK | **3.50 or newer** (stable), Dart 3.14 |
| Android Studio | latest, with the **Flutter** and **Dart** plugins |
| Android SDK | Platform 36 + Build-Tools (Android Studio installs these) |
| JDK | 17+ (bundled with Android Studio) |

> This project uses Flutter 3.50's `material_ui` package (Material moved out of the core SDK). On an older Flutter, upgrade first: `flutter upgrade`.

### Steps

1. Unzip `homebite.zip` somewhere without spaces in the path (e.g. `C:\dev\homebite`).
2. Android Studio → **File → Open** → choose the `homebite` folder (the one that contains `pubspec.yaml`).
3. When the banner says *"Pub get has not been run"*, click **Get dependencies** (or run `flutter pub get` in the terminal).
4. If Flutter asks about Android licenses, run in the terminal: `flutter doctor --android-licenses` and accept.
5. **Device Manager → Create device** (e.g. Pixel 8, API 34 or newer) → start it. Or plug in an Android phone with USB debugging on.
6. Pick the device in the toolbar and press **Run ▶** (`main.dart`).

The first build downloads Gradle and the Android dependencies, so it can take 5–10 minutes. Later builds are fast.

Command-line alternative:

```bash
flutter pub get
flutter run            # on a connected device / emulator
flutter build apk      # build/app/outputs/flutter-apk/app-release.apk
```

### Demo accounts (built-in data)

| Who | Phone | OTP |
|---|---|---|
| Any customer | any Jordanian mobile, e.g. `0791234567` | `123456` |
| Seller (مطبخ أم خالد) | `0791111111` | `123456` |
| Admin | `0790000000` | `123456` |

Things to try:

- Order from **حلويات بيت لمى** or **سفرة أم أحمد**: the demo kitchens move your order through *accepted → preparing → ready → on the way → delivered* automatically, so you can watch live tracking and then leave a review.
- Log in as the **seller** to accept/reject orders, edit the menu, pause orders and see sales.
- Log in as the **admin** to approve the pending kitchen **معمول تيتا**.
- Promo codes: `AHLA10`, `MANSAF2`, `HELWE`.
- **حسابي → عن التطبيق → رجّع البيانات التجريبية** resets the demo data.

---

## 2. Project structure

```
lib/
  main.dart, app.dart            entry point, MaterialApp.router (Arabic, RTL)
  core/
    constants/                   app config, Jordan areas, asset paths
    theme/                       colors (#E87532 …), Tajawal typography, component themes
    routing/                     GoRouter: routes, auth guard, bottom-nav shell
    utils/                       money (fils ↔ JOD), Jordanian phone validation, Arabic search, dates, geo
    widgets/                     shared UI: images, cards, empty/error/loading states, steppers, dialogs
  data/
    models/                      User, Business, Product, Order, Review, Promotion, …
    repositories/repositories.dart   interfaces the UI depends on
    repositories/mock/           on-device database + realistic Jordanian seed data
    repositories/firebase/       Firestore / Auth / Storage / Functions implementations
    services/                    order pricing rules, location, push notifications
    backend.dart, providers.dart picks mock or Firebase; Riverpod providers
  features/
    onboarding/ authentication/ home/ search/ businesses/ products/
    cart/ checkout/ orders/ favorites/ profile/ notifications/ seller/ admin/
firebase/
  firestore.rules  storage.rules  firestore.indexes.json
  functions/       placeOrder (server-side checkout), notifications, stock, ratings
  seed/            demo catalog for Firestore
test/              business-rule unit tests + widget tests
```

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

**State management:** Riverpod 3 (`Notifier`, `StreamProvider`). **Navigation:** go_router 18 with a `StatefulShellRoute` for the five tabs (الرئيسية، اكتشف، طلباتي، المفضلة، حسابي).

---

## 3. Connect Firebase (production backend)

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com) and upgrade to the **Blaze** plan (needed for Cloud Functions and phone auth).
2. Enable:
   - **Authentication** → Sign-in method → **Phone** and **Google**.
   - **Firestore Database** (production mode).
   - **Storage**.
3. In the project folder:
   ```bash
   dart pub global activate flutterfire_cli
   npm install -g firebase-tools
   firebase login
   flutterfire configure        # pick your project, Android + iOS
   ```
   This adds `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` and the Google Services Gradle plugin.
4. For phone and Google sign-in on Android, add your **SHA-1 and SHA-256** fingerprints in Project settings → Your apps (get them with `cd android && ./gradlew signingReport`).
5. Deploy rules, indexes and functions:
   ```bash
   cd firebase/functions && npm install && cd ../..
   firebase use <your-project-id>
   firebase deploy --only firestore,storage,functions
   ```
6. Load the demo catalog (optional):
   ```bash
   cd firebase/functions
   GCLOUD_PROJECT=<your-project-id> npm run seed
   ```
7. In `lib/core/constants/app_config.dart` set:
   ```dart
   static const BackendMode backend = BackendMode.firebase;
   ```
8. Run the app, sign in once, then in Firestore add `"admin"` to the `roles` array of your document in `users` to become an admin.

If Firebase fails to start (for example, the config files are missing), the app falls back to the demo data and logs the reason.

---

## 4. Business rules → where they're enforced

| Rule | App (both backends) | Firebase server |
|---|---|---|
| 1. Sellers manage only their kitchen & products | `MockSellerRepository._assertOwner` | `firestore.rules` → businesses / products |
| 2. Sellers only see their own orders | `sellerOrdersProvider`, order details screen | `firestore.rules` → orders read/update |
| 3. Browse freely, sign in to check out | `Routes.isProtected` + router redirect | callable requires auth |
| 4. One kitchen per checkout | `CartController.add` (asks to replace the cart) | `pricing.snapshotItems` |
| 5. Zero stock can't be ordered | `Product.canOrder`, cart & product screen | `pricing.snapshotItems` |
| 6. Kitchens can pause orders | switch in seller dashboard, `Business.canReceiveOrders` | `pricing.checkBusiness` |
| 7. Availability re-checked at checkout | `OrderPricing.snapshotItems` in `placeOrder` | `placeOrder` transaction |
| 8. Prices stored as a snapshot | `OrderItem.unitPriceFils` (prices recomputed from live products, never trusted from the cart) | `placeOrder` |
| 9. Admin approves sellers | admin screen; kitchens start `pending` | rules: only admins change `status` |
| 10. Configurable delivery fees | admin → الإعدادات (`settings/platform`) | `pricing.deliveryFee` |

Customer phone and address are visible only to the customer, the kitchen that received the order, and admins. ID documents are stored as private Storage paths (never public links) and only admins can open them.

---

## 5. Tests

```bash
flutter analyze
flutter test                         # 21 tests: rules, pricing, search, analytics, app flows
cd firebase/functions && npm test    # server pricing rules
```

---

## 6. Notes and next steps

- **Online payment** is shown as "قريباً". Cash on delivery works end to end. The `PaymentMethod.online` value and order fields are ready for a gateway (e.g. a CliQ / card provider via a Cloud Function).
- **Location** uses GPS + a list of Amman, Zarqa, Salt and Irbid areas. A map picker can be added later.
- **Food photos** are Unsplash stand-ins ([credits](docs/IMAGE_CREDITS.md)); real kitchens upload their own.
- **Push notifications:** on the Firebase backend the device registers with FCM and the functions send pushes. Test this on a real device.
- App ID is `jo.homebite.app`. Change it in `android/app/build.gradle.kts` before publishing, and add your own release signing key.
