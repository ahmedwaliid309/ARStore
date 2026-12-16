import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:decora/main.dart' as app;

// ───────── عدّلي القيم دي بس حسب الواجهة عندكم ─────────
const testEmail = 'ahmed@gmail.com';
const testPassword = 'ana2026ana';
const loginButtonText = 'Login';
const skipOnboardingText = 'Skip';
const productName = 'Nordic Sofa'; // منتج رقم 1 في الـ seed
const addToCartText = 'Add to cart';
const cartTabText = 'Cart';
const favoritesTabText = 'Favorites';
const profileTabText = 'Profile';
const logoutText = 'Log out';
// ─────────────────────────────────────────────────────────

/// بيستنى لحد ما الـ finder يلاقي حاجة (Firebase بيتأخر، فـ pumpAndSettle لوحده مش كفاية)
Future<void> waitFor(WidgetTester t, Finder f,
    {Duration timeout = const Duration(seconds: 25)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 250));
    if (f.evaluate().isNotEmpty) return;
  }
    dumpScreen(t, 'TIMEOUT waiting for $f');
  throw TestFailure('Not found within ${timeout.inSeconds}s: $f');
}

Future<void> tapText(WidgetTester t, String text) async {
  final f = find.text(text);

  await waitFor(t, f);

  await t.tap(f.first);
  await t.pump(const Duration(milliseconds: 500));
}

void dumpScreen(WidgetTester t, String label) {
  final texts = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .toList();
  debugPrint('=== $label ===');
  debugPrint('Texts: $texts');
  debugPrint('TextFields: ${find.byType(TextField).evaluate().length}');
  debugPrint('Buttons: ${find.byType(ElevatedButton).evaluate().length}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Full user flow', (t) async {
    app.main();
    await t.pump(const Duration(seconds: 3));

    // ── Onboarding ──

    await waitFor(t, find.text('Skip'));

    final skipButton = find.text('Skip');

    debugPrint('Skip found: ${skipButton.evaluate().length}');

    await t.ensureVisible(skipButton);
    await t.tap(skipButton);

    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();

    dumpScreen(t, 'after skip tap');

    // ── Login (لو مش مسجل دخول) ──
    final fields = find.byType(TextFormField);
    if (fields.evaluate().length >= 2) {
      await t.enterText(fields.at(0), testEmail);
      await t.enterText(fields.at(1), testPassword);
      await t.pump();
      await t.tap(find.widgetWithText(ElevatedButton, loginButtonText).first);
    }

    // ── Home: لازم المنتجات تظهر من Firestore ──
    await waitFor(t, find.text(productName));
    expect(find.text(productName), findsWidgets);

    // ── Product Details ──
    await t.tap(find.text(productName).first);
    await t.pump(const Duration(seconds: 2));
    expect(find.text(productName), findsWidgets);

    // زرار AR موجود (بس مش هنفتحه: محتاج كاميرا حقيقية)
    expect(find.textContaining('AR'), findsWidgets);

    // ── Add to cart ──
    await tapText(t, addToCartText);

    // ── Back ثم Cart ──
    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 1));
    await tapText(t, cartTabText);
    await waitFor(t, find.text(productName));
    expect(find.text(productName), findsWidgets);

    // ── Favorites tab بيفتح من غير crash ──
    await tapText(t, favoritesTabText);
    await t.pump(const Duration(seconds: 2));
    expect(tester(t), isTrue);

    // ── Logout ──
    await tapText(t, profileTabText);
    await tapText(t, logoutText);
    await waitFor(t, find.byType(TextFormField)); // رجعنا لشاشة Login
  });
}

bool tester(WidgetTester t) =>
    !t.takeException().toString().contains('Exception');
