import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runnershub/services/api_services.dart';
import 'package:runnershub/main.dart';
import 'package:runnershub/models/gear_item.dart';
import 'package:runnershub/models/user_profile.dart';
import 'package:runnershub/views/gear_selection_page.dart';
import 'package:runnershub/views/main_user_page.dart';
import 'package:runnershub/state/app_state.dart';
import 'package:runnershub/configs/app_theme.dart';
import 'package:runnershub/widgets/gear_card.dart';
import 'package:runnershub/widgets/quantity_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App opens on runner onboarding', (tester) async {
    await tester.pumpWidget(const RunnersHubApp());
    await tester.pumpAndSettle();

    expect(find.text('Gear up for\nevery mile.'), findsOneWidget);
    expect(find.text('Continue to Sign Up'), findsOneWidget);
    expect(find.text('Road & Race'), findsOneWidget);
    expect(find.text('Admin Login'), findsNothing);
    expect(find.text('KIT BUDGET PREVIEW'), findsNothing);
    expect(
        find.text('Carbon racers, shades & race-day singlets'), findsNothing);
    expect(find.text('KES / kit'), findsNothing);
  });

  testWidgets('Onboarding login link opens the login form', (tester) async {
    await tester.pumpWidget(const RunnersHubApp());
    await tester.pumpAndSettle();

    final loginLink = find.text('Already have an account? Log in');
    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Full name'), findsNothing);
    expect(find.text('KIT BUDGET TARGETS'), findsNothing);
  });

  testWidgets('Onboarding passes the selected focus and runner profile',
      (tester) async {
    await tester.pumpWidget(const RunnersHubApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trail & Ultra'));
    final continueButton = find.text('Continue to Sign Up');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Trail & Ultra · EU 42 · 30.0 km/wk'),
      findsOneWidget,
    );
    expect(find.text('KIT BUDGET TARGETS'), findsNothing);
    expect(find.text('Gear Budget'), findsNothing);
  });

  test('Signing in does not create a demo shopping bag', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    const profile = UserProfile(
      name: 'New Runner',
      email: 'new@example.com',
    );

    await state.signIn(profile);

    expect(state.gear, isEmpty);
    expect(state.bagEntries, isEmpty);
    state.dispose();
  });

  test('Weekly distance updates cache per user', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    const profile = UserProfile(
      name: 'Mileage Runner',
      email: 'runner@example.com',
      focus: 'daily',
      shoeSizeEu: 42,
      weeklyKm: 30,
    );
    await state.signIn(profile);

    await state.updateWeeklyKm(50.04);
    expect(state.user?.weeklyKm, 50);

    await state.updateWeeklyKm(55);
    expect(state.user?.weeklyKm, 55);

    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getString(
      'runnershub.weeklyKm.runner%40example.com',
    );
    expect(cached, isNotNull);
    expect(cached, contains('"weekly_km":55.0'));
    expect(cached, isNot(contains('target_')));
    state.dispose();
  });

  test('Shopping bag persists during the day and resets on the next day',
      () async {
    SharedPreferences.setMockInitialValues({});
    var now = DateTime(2026, 12, 8, 23, 55);
    const profile = UserProfile(
      name: 'Bag Runner',
      email: 'bag@example.com',
    );
    const shoe = GearItem(
      id: '1',
      name: 'AeroStride Carbon Pro',
      category: 'Shoes',
      sizeSpec: 'EU 39-45 · Carbon Plate',
      priceKes: 18500,
      weightGrams: 205,
      stock: 14,
      rating: 4.9,
    );

    final firstSession = AppState(clock: () => now);
    await firstSession.signIn(profile);
    await firstSession.addBagEntry(shoe, 1, selectedSize: 'EU 42', at: now);
    firstSession.dispose();

    final reopenedSession = AppState(clock: () => now);
    await reopenedSession.signIn(profile);
    expect(reopenedSession.totalBagKes, 18500);

    now = DateTime(2026, 12, 9);
    expect(reopenedSession.bagEntries, isEmpty);
    expect(reopenedSession.totalBagKes, 0);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    reopenedSession.dispose();

    final nextDaySession = AppState(clock: () => now);
    await nextDaySession.signIn(profile);
    expect(nextDaySession.bagEntries, isEmpty);
    nextDaySession.dispose();
  });

  test('Checkout creates an order and clears the shopping bag', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 8, 10, 30);
    const profile = UserProfile(
      name: 'Checkout Runner',
      email: 'checkout@example.com',
    );
    const shades = GearItem(
      id: '3',
      name: 'Velocity Polarized Shades',
      category: 'Shades',
      sizeSpec: 'UV400 · Anti-Bounce Frame',
      priceKes: 4200,
      weightGrams: 24,
      stock: 22,
      rating: 4.8,
    );

    final state = AppState(clock: () => now);
    await state.signIn(profile);
    await state.addBagEntry(shades, 2, selectedSize: 'One Size', at: now);
    expect(state.totalBagKes, 8400);

    final order = await state.checkoutBag();
    expect(order, isNotNull);
    expect(order!.itemCount, 2);
    expect(order.totalKes, 8400);
    expect(state.bagEntries, isEmpty);
    expect(state.orders.length, 1);
    state.dispose();
  });

  test('Gear image URL is optional and decoded when present', () {
    final shoe = GearItem.fromJson({
      'id': 1,
      'name': 'AeroStride Carbon Pro',
      'category': 'Shoes',
      'size_spec': 'EU 39-45 · Carbon Plate',
      'price_kes': 18500,
      'weight_grams': 205,
      'stock': 14,
      'rating': 4.9,
      'image_url': 'assets/products/shoes_carbon.jpg',
    });

    expect(shoe.imageUrl, 'assets/products/shoes_carbon.jpg');
    expect(
      GearItem.fromJson({
        'id': 2,
        'name': 'FinishLine 24-Medal Hanger',
        'category': 'Medal Hangers',
        'size_spec': 'Brushed Steel · 45 cm',
        'price_kes': 3200,
        'weight_grams': 680,
        'stock': 19,
        'rating': 4.9,
      }).imageUrl,
      isNull,
    );
  });

  test('Uploaded product image paths resolve relative to the API', () {
    expect(
      ApiService.imageUri('uploads/photo.jpg').path,
      endsWith('/uploads/photo.jpg'),
    );
  });

  testWidgets('Gear cards show their bundled photo', (tester) async {
    const shoe = GearItem(
      id: '1',
      name: 'AeroStride Carbon Pro',
      category: 'Shoes',
      sizeSpec: 'EU 39-45 · Carbon Plate',
      priceKes: 18500,
      weightGrams: 205,
      stock: 14,
      rating: 4.9,
      imageUrl: 'assets/products/shoes_carbon.jpg',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: GearCard(gear: shoe)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Tapping gear opens image and size details sheet',
      (tester) async {
    const shoe = GearItem(
      id: '1',
      name: 'AeroStride Carbon Pro',
      category: 'Shoes',
      sizeSpec: 'EU 39-45 · Carbon Plate',
      priceKes: 18500,
      weightGrams: 205,
      stock: 14,
      rating: 4.9,
      colorway: 'Cloud / Charcoal',
      imageUrl: 'assets/products/pexels_shoe_neutral.jpg',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GearCard(gear: shoe, onTap: null),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () => showQuantitySheet(context, gear: shoe),
              child: const Text('Open gear'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open gear'));
    await tester.pumpAndSettle();

    expect(find.text('AeroStride Carbon Pro'), findsOneWidget);
    expect(find.text('Cloud / Charcoal'), findsOneWidget);
    expect(find.text('EU 39-45 · Carbon Plate'), findsOneWidget);
    expect(find.text('SELECT SIZE / FIT'), findsOneWidget);
    expect(find.text('EU 42'), findsOneWidget);
    expect(find.text('Add to Bag'), findsOneWidget);
  });

  testWidgets('Store catalog filters by category and search query',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    state.addGear(const GearItem(
      id: '1',
      name: 'AeroStride Carbon Pro',
      category: 'Shoes',
      sizeSpec: 'EU 39-45 · Carbon Plate',
      priceKes: 18500,
      weightGrams: 205,
      stock: 14,
      rating: 4.9,
      colorway: 'Volt / Black',
      imageUrl: 'assets/products/shoes_carbon.jpg',
    ));
    state.addGear(const GearItem(
      id: '2',
      name: 'FinishLine 24-Medal Hanger',
      category: 'Medal Hangers',
      sizeSpec: 'Brushed Steel · 45 cm',
      priceKes: 3200,
      weightGrams: 680,
      stock: 19,
      rating: 4.9,
      imageUrl: 'assets/products/medal_hanger.jpg',
    ));

    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const GearSelectionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AeroStride Carbon Pro'), findsOneWidget);
    expect(find.text('FinishLine 24-Medal Hanger'), findsOneWidget);
    expect(find.text('Volt / Black'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Medal Hangers'));
    await tester.pumpAndSettle();

    expect(find.text('FinishLine 24-Medal Hanger'), findsOneWidget);
    expect(find.text('AeroStride Carbon Pro'), findsNothing);

    state.dispose();
  });

  testWidgets('Store dashboard renders bag, checkout, and recent orders',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 8, 10, 30);
    final state = AppState(clock: () => now);
    await state.signIn(const UserProfile(
      name: 'Wanjiku Kamau',
      email: 'wanjiku@example.com',
    ));
    await state.addBagEntry(
      const GearItem(
        id: '6',
        name: 'Summit 12L Hydration Vest',
        category: 'Vests',
        sizeSpec: 'S/M/L · Dual 500ml Flasks',
        priceKes: 9600,
        weightGrams: 190,
        stock: 12,
        rating: 4.9,
        imageUrl: 'assets/products/vest_hydration.jpg',
      ),
      1,
      selectedSize: 'M',
      at: now,
    );

    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const MainUserPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back, Wanjiku!'), findsOneWidget);
    expect(find.text('Admin portal'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Checkout Bag · KES 9,600'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Checkout Bag · KES 9,600'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Summit 12L Hydration Vest'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Summit 12L Hydration Vest'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Runner Profile'), findsOneWidget);
    expect(find.text('wanjiku@example.com'), findsOneWidget);

    await tester.tap(find.text('Gear'));
    await tester.pumpAndSettle();
    expect(find.text('Running Gear'), findsOneWidget);

    await tester.tap(find.text('Bag'));
    await tester.pumpAndSettle();
    expect(find.text('Your Bag'), findsOneWidget);
    expect(find.text('Summit 12L Hydration Vest'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back, Wanjiku!'), findsOneWidget);

    state.dispose();
  });
}
