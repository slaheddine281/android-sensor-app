import 'package:flutter/material.dart';
import 'app_settings_state.dart';
import 'auth_state.dart';
import 'inventory_state.dart';
import 'marketplace_state.dart';
import 'notification_state.dart';
import 'user_state.dart';
import 'wallet_state.dart';
import '../features/food/state/food_state.dart';
import '../services/mock_biometric_service.dart';

class AppStateProvider extends InheritedWidget {
  final AuthState authState;
  final UserState userState;
  final NotificationState notificationState;
  final AppSettingsState settingsState;
  final MockBiometricService biometricService;
  final MarketplaceState marketplaceState;
  final WalletState walletState;
  final InventoryState inventoryState;
  final FoodState foodState;

  const AppStateProvider({
    super.key,
    required this.authState,
    required this.userState,
    required this.notificationState,
    required this.settingsState,
    required this.biometricService,
    required this.marketplaceState,
    required this.walletState,
    required this.inventoryState,
    required this.foodState,
    required super.child,
  });

  static AppStateProvider of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<AppStateProvider>();
    assert(provider != null, 'No AppStateProvider found in context');
    return provider!;
  }

  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) => true;
}

extension AppStateExtensions on BuildContext {
  AuthState get auth => AppStateProvider.of(this).authState;
  UserState get users => AppStateProvider.of(this).userState;
  NotificationState get notifications =>
      AppStateProvider.of(this).notificationState;
  AppSettingsState get settings => AppStateProvider.of(this).settingsState;
  MockBiometricService get biometrics =>
      AppStateProvider.of(this).biometricService;
  MarketplaceState get marketplace =>
      AppStateProvider.of(this).marketplaceState;
  WalletState get wallet => AppStateProvider.of(this).walletState;
  InventoryState get inventory => AppStateProvider.of(this).inventoryState;
  FoodState get food => AppStateProvider.of(this).foodState;
}
