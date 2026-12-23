import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/core/theme/app_theme.dart';
import 'package:stepquest/features/food/data/food_catalog.dart';
import 'package:stepquest/features/food/models/fridge_item.dart';
import 'package:stepquest/features/food/models/meal.dart';
import 'package:stepquest/features/food/screens/food_home_screen.dart';
import 'package:stepquest/features/food/screens/fridge_screen.dart';
import 'package:stepquest/features/food/state/food_state.dart';
import 'package:stepquest/services/mock_biometric_service.dart';
import 'package:stepquest/state/app_settings_state.dart';
import 'package:stepquest/state/app_state_provider.dart';
import 'package:stepquest/state/auth_state.dart';
import 'package:stepquest/state/inventory_state.dart';
import 'package:stepquest/state/marketplace_state.dart';
import 'package:stepquest/state/notification_state.dart';
import 'package:stepquest/state/user_state.dart';
import 'package:stepquest/state/wallet_state.dart';

void main() {
  group('EcoFood catalog & models', () {
    test('FridgeItem serialization preserves name, calories and quantity', () {
      const item = FridgeItem(name: 'Œufs', calories: 78, quantity: 4);
      expect(FridgeItem.fromMap(item.toMap()), item);
    });

    test('Meal serialization round-trip', () {
      const meal = Meal(
        name: 'Omelette aux épinards',
        ingredients: ['Œufs', 'Épinards'],
        calories: 320,
        steps: 'Battez les œufs.',
      );
      final restored = Meal.fromMap(meal.toMap());
      expect(restored.name, meal.name);
      expect(restored.ingredients, meal.ingredients);
      expect(restored.calories, meal.calories);
      expect(restored.steps, meal.steps);
    });

    test('Catalog includes generic foods like apple and avocado', () {
      final names = FoodCatalog.fridgeCatalog.map((i) => i.name).toList();
      expect(names, contains('Pomme'));
      expect(names, contains('Avocat'));
      expect(FoodCatalog.fridgeCatalog.length, greaterThanOrEqualTo(20));
    });

    test('Catalog suggests only meals whose ingredients are in the fridge', () {
      final all = FoodCatalog.suggestMeals(FoodCatalog.sampleFridge);
      expect(all.map((m) => m.name), contains('Omelette aux épinards'));
      expect(all.map((m) => m.name), isNot(contains('Tartine avocat et œuf')));

      final partial = FoodCatalog.suggestMeals(const [
        FridgeItem(name: 'Banane', calories: 105),
        FridgeItem(name: 'Yaourt', calories: 100),
      ]);
      expect(partial.map((m) => m.name), ['Bol banane et yaourt']);
    });

    test('Ingredient matching is case-insensitive', () {
      final partial = FoodCatalog.suggestMeals(const [
        FridgeItem(name: 'banane', calories: 105),
        FridgeItem(name: 'YAOURT', calories: 100),
      ]);
      expect(partial.map((m) => m.name), ['Bol banane et yaourt']);
    });

    test('Reward scales with meal calories', () {
      const small = Meal(
        name: 'Petit',
        ingredients: [],
        calories: 210,
        steps: '',
      );
      const large = Meal(
        name: 'Grand',
        ingredients: [],
        calories: 540,
        steps: '',
      );
      expect(FoodCatalog.rewardFor(small).coins, 5);
      expect(FoodCatalog.rewardFor(large).coins, 14);
      expect(FoodCatalog.rewardFor(large).xp, greaterThan(FoodCatalog.rewardFor(small).xp));
    });
  });

  group('FoodState & RPG rewards', () {
    test('Toggling a fridge item updates suggestions', () {
      final state = FoodState();
      final initial = state.suggestions.length;
      expect(state.isSelected('Banane'), true);
      state.toggleFridgeItem(const FridgeItem(name: 'Banane', calories: 105));
      expect(state.isSelected('Banane'), false);
      expect(state.suggestions.length, initial - 1);
      state.toggleFridgeItem(const FridgeItem(name: 'Banane', calories: 105));
      expect(state.suggestions.length, initial);
    });

    test('Available items exclude selected ones and custom items can be added', () {
      final state = FoodState();
      expect(state.availableItems.map((i) => i.name), contains('Pomme'));
      expect(state.availableItems.map((i) => i.name), isNot(contains('Banane')));

      state.addFridgeItem(const FridgeItem(name: 'Avocat', calories: 160));
      expect(state.isSelected('Avocat'), true);
      expect(state.availableItems.map((i) => i.name), isNot(contains('Avocat')));
    });

    test('Logging a meal awards Coins, XP, calories and a notification', () {
      final wallet = WalletState(initialBalance: 1250);
      final notifications = NotificationState();
      final initialUnread = notifications.unreadCount;
      final state = FoodState(wallet: wallet, notifications: notifications);
      final meal = FoodCatalog.meals.first;
      final reward = state.logMeal(meal);

      expect(wallet.balance, 1250 + reward.coins);
      expect(state.totalXp, reward.xp);
      expect(state.caloriesIn, meal.calories);
      expect(state.netCalories, meal.calories);
      expect(state.loggedMeals.length, 1);
      expect(notifications.unreadCount, initialUnread + 1);
      expect(notifications.notifications.first.title, contains(meal.name));
    });

    test('Steps contribute to burned calories and net calories', () {
      final state = FoodState();
      state.onSteps(1000);
      expect(state.caloriesBurned, 40);
      expect(state.netCalories, -40);
      expect(state.remainingCalories, 2040);
    });
  });

  group('Food UI', () {
    Widget createTestApp(Widget child) {
      final authState = AuthState();
      final userState = UserState();
      final notificationState = NotificationState();
      final walletState = WalletState(initialBalance: 1250);
      return AppStateProvider(
        authState: authState,
        userState: userState,
        notificationState: notificationState,
        settingsState: AppSettingsState(),
        biometricService: MockBiometricService(),
        marketplaceState: MarketplaceState(),
        walletState: walletState,
        inventoryState: InventoryState([]),
        foodState: FoodState(
          wallet: walletState,
          auth: authState,
          users: userState,
          notifications: notificationState,
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: child,
        ),
      );
    }

    testWidgets('FoodHomeScreen renders EcoFood summary and Food tab',
        (tester) async {
      await tester.pumpWidget(createTestApp(const FoodHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('EcoFood'), findsOneWidget);
      expect(find.text('Objectif du jour'), findsOneWidget);
      expect(find.text('2000 kcal'), findsOneWidget);
      expect(find.text('Alimentation'), findsOneWidget);
      expect(find.text('7'), findsWidgets);
    });

    testWidgets('FoodHomeScreen opens FridgeScreen when tapping Mon frigo',
        (tester) async {
      await tester.pumpWidget(createTestApp(const FoodHomeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mon frigo'));
      await tester.pumpAndSettle();

      expect(find.text('Mon frigo'), findsWidgets);
      expect(find.text('Dans mon frigo'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ajouter au frigo'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Ajouter au frigo'), findsOneWidget);
    });

    testWidgets('FridgeScreen toggles items and filters by search',
        (tester) async {
      await tester.pumpWidget(createTestApp(const FridgeScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Pomme'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Pomme'));
      await tester.pumpAndSettle();
      expect(find.textContaining('8 aliments'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'avocat');
      await tester.pumpAndSettle();
      expect(find.text('Avocat'), findsOneWidget);
      expect(find.text('Banane'), findsNothing);
    });
  });
}
