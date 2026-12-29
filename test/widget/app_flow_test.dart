import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homebite/app.dart';
import 'package:homebite/core/routing/app_router.dart';
import 'package:homebite/core/routing/routes.dart';
import 'package:homebite/data/backend.dart';
import 'package:homebite/data/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester, Map<String, Object> prefs) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final backend = await tester.runAsync(() => Backend.mock(sp, simulate: false));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPrefsProvider.overrideWithValue(sp),
      backendProvider.overrideWithValue(backend!),
    ],
    child: const HomeBiteApp(),
  ));
}

Future<void> _settle(WidgetTester tester, [int steps = 12]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  testWidgets('first launch: splash, onboarding, then login with guest browsing', (tester) async {
    await _pumpApp(tester, {});
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('هوم بايت'), findsWidgets);
    await _settle(tester, 10);

    expect(find.text('نفسك بأكلة بيتية طيبة؟'), findsOneWidget);
    expect(find.byType(Directionality), findsWidgets);
    expect(Directionality.of(tester.element(find.text('التالي'))), TextDirection.rtl);

    await tester.tap(find.text('تخطّي'));
    await _settle(tester);
    expect(find.text('وين بدك نوصّلك الأكل؟'), findsOneWidget);
  });

  testWidgets('returning guest lands on home, opens a kitchen and adds to cart', (tester) async {
    await _pumpApp(tester, {'onboarding_done': true});
    await _settle(tester, 12);

    expect(find.text('شو نفسك تاكل اليوم؟'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('مطابخ بيتية مميزة'), findsOneWidget);

    // Open a kitchen from the featured list.
    await tester.ensureVisible(find.text('سفرة أم أحمد').first);
    await _settle(tester, 2);
    await tester.tap(find.text('سفرة أم أحمد').first);
    await _settle(tester);
    expect(find.text('المنيو'), findsOneWidget);

    // Open a dish and add it to the cart.
    await tester.ensureVisible(find.text('منسف بلدي بالجميد الكركي').first);
    await _settle(tester, 2);
    await tester.tap(find.text('منسف بلدي بالجميد الكركي').first);
    await _settle(tester);
    expect(find.text('الحجم'), findsOneWidget);
    expect(find.textContaining('9.00 د.أ'), findsWidgets);
    await tester.tap(find.textContaining('ضيف للسلة'));
    await _settle(tester, 6);

    expect(find.text('شوف السلة'), findsWidgets);
  });

  testWidgets('checkout requires sign-in (rule 3)', (tester) async {
    await _pumpApp(tester, {'onboarding_done': true});
    await _settle(tester, 12);
    final container = ProviderScope.containerOf(tester.element(find.text('الرئيسية')));
    container.read(routerProvider).go(Routes.checkout);
    await _settle(tester);
    expect(find.text('ابعتلي رمز التحقق'), findsOneWidget);
    expect(find.text('تصفّح كضيف'), findsOneWidget);
  });
}
