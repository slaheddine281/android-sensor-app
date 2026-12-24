import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/core/navigation/app_router.dart';
import 'package:stepquest/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stepquest/features/exercises/exercises_scope.dart';
import 'package:stepquest/features/exercises/models/exercise_type.dart';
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

  test('userNavItems keeps 5 accessible tabs with Exercices at index 1', () {
    final items = AppBottomNavigation.userNavItems;
    expect(items.length, 5);
    expect(items.map((e) => e.label).toList(), [
      'Accueil',
      'Exercices',
      'Boutique',
      'Profil',
      'Alimentation',
    ]);
  });

  testWidgets('bottom nav fits on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      createTestApp(
        Scaffold(
          bottomNavigationBar: AppBottomNavigation(
            currentIndex: 4,
            onTap: (_) {},
            items: AppBottomNavigation.userNavItems,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
  });

  test('valid exercise session awards Coins to WalletState', () async {
    SharedPreferences.setMockInitialValues({});
    final wallet = WalletState(initialBalance: 0);
    final notifications = NotificationState();
    final state = ExercisesState(
      wallet: wallet,
      auth: AuthState(),
      users: UserState(),
      notifications: notifications,
    );
    addTearDown(state.dispose);

    final outcome = await state.recordSession(
      userId: 'user-1',
      type: ExerciseType.implemented.first,
      difficulty: 1,
      startedAt: DateTime.now(),
      durationMs: 60000,
      expectedDurationMs: 60000,
      score: 120,
      targetScore: 100,
      primaryMetric: 12,
      flaggedCheatCount: 0,
      cheatDurationMs: 0,
      checkpoints: const [],
      currentUserLevel: 1,
    );

    expect(outcome.session.isValid, isTrue);
    expect(outcome.coinsEarned, greaterThan(0));
    expect(wallet.balance, outcome.coinsEarned);
    expect(notifications.notifications, isNotEmpty);
  });

  testWidgets('Exercices bottom nav opens ExercisesHubScreen', (tester) async {
    await tester.pumpWidget(createTestApp(const FoodHomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Exercices'), findsOneWidget);
    await tester.tap(find.text('Exercices'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('Exercices'), findsWidgets);
    expect(find.text('Daily Mix'), findsOneWidget);
    expect(find.text('Squat Tower'), findsOneWidget);
  });
}
