import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/core/navigation/app_router.dart';
import 'package:stepquest/core/theme/app_theme.dart';
import 'package:stepquest/features/exercises/exercises_scope.dart';
import 'package:stepquest/features/exercises/state/exercises_state.dart';
import 'package:stepquest/features/food/screens/food_home_screen.dart';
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
import 'package:stepquest/widgets/app_bottom_navigation.dart';

void main() {
  Widget createTestApp(Widget child) {
    final auth = AuthState();
    final users = UserState();
    final notifications = NotificationState();
    final wallet = WalletState(initialBalance: 0);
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
      child: ExercisesScope(
        exercisesState: ExercisesState(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: child,
          onGenerateRoute: (settings) =>
              AppRoutes.onGenerateRoute(settings, auth),
        ),
      ),
    );
  }

  test('userNavItems exposes Exercices at index 1', () {
    final items = AppBottomNavigation.userNavItems;
    expect(items.length, 6);
    expect(items[1].label, 'Exercices');
    expect(items[5].label, 'Alimentation');
  });

  testWidgets('Exercices bottom nav opens ExercisesHubScreen', (tester) async {
    await tester.pumpWidget(createTestApp(const FoodHomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Exercices'), findsOneWidget);
    await tester.tap(find.text('Exercices'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('Exercices'), findsWidgets);
    expect(find.textContaining('Chargement'), findsOneWidget);
  });
}
