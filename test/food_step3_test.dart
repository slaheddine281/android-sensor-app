import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/core/theme/app_theme.dart';
import 'package:stepquest/features/food/data/food_catalog.dart';
import 'package:stepquest/features/food/screens/food_home_screen.dart';
import 'package:stepquest/features/food/screens/meal_detail_screen.dart';
import 'package:stepquest/features/food/screens/suggestions_screen.dart';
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
  Widget createTestApp(Widget child) {
    final auth = AuthState();
    final users = UserState();
    final notifications = NotificationState();
    final wallet = WalletState(initialBalance: 100);
    return AppStateProvider(
      authState: auth,
      userState: users,
      notificationState: notifications,
      settingsState: AppSettingsState(),
      biometricService: MockBiometricService(),
      marketplaceState: MarketplaceState(),
      walletState: wallet,
      inventoryState: InventoryState([]),
      foodState: FoodState(
        wallet: wallet,
        auth: auth,
        users: users,
        notifications: notifications,
      ),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  testWidgets('SuggestionsScreen lists ready meals and opens detail',
      (tester) async {
    await tester.pumpWidget(createTestApp(const SuggestionsScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Avec votre frigo'), findsOneWidget);
    expect(find.text('Bol banane et yaourt'), findsOneWidget);
    await tester.tap(find.text('Bol banane et yaourt'));
    await tester.pumpAndSettle();
    expect(find.text('D?tails du repas'), findsOneWidget);
    expect(find.text('Enregistrer ce repas'), findsOneWidget);
  });

  testWidgets('MealDetailScreen logs meal, awards rewards and opens journal',
      (tester) async {
    final meal = FoodCatalog.meals.first;
    await tester.pumpWidget(
      createTestApp(MealDetailScreen(meal: meal)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enregistrer ce repas'));
    await tester.pumpAndSettle();

    expect(find.text('Journal des repas'), findsOneWidget);
    expect(find.text(meal.name), findsOneWidget);
    final reward = FoodCatalog.rewardFor(meal);
    expect(find.textContaining('+${reward.coins} Coins'), findsWidgets);
  });

  testWidgets('FoodHomeScreen cards open Suggestions and MealLog',
      (tester) async {
    await tester.pumpWidget(createTestApp(const FoodHomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Suggestions'));
    await tester.pumpAndSettle();
    expect(find.text('Suggestions de repas'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Journal des repas'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Journal des repas'));
    await tester.pumpAndSettle();
    expect(find.text('Journal des repas'), findsOneWidget);
    expect(find.textContaining('Aucun repas enregistr?'), findsOneWidget);
  });
}
