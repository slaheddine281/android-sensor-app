import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:stepquest/core/theme/app_theme.dart';
import 'package:stepquest/features/food/screens/fridge_screen.dart';
import 'package:stepquest/features/food/services/open_food_facts_service.dart';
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
  test('Parses generic food results with kcal and deduplicates names', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'world.openfoodfacts.org');
      expect(request.url.queryParameters['search_terms'], 'avocado');
      return Response(
        jsonEncode({
          'products': [
            {
              'product_name': 'Avocados',
              'nutriments': {'energy-kcal_100g': 190},
              'image_front_small_url': 'https://example.com/avocado.jpg',
            },
            {
              'product_name_fr': 'Avocats',
              'nutriments': {'energy-kj_100g': 836},
            },
            {
              'product_name': 'Avocados',
              'nutriments': {'energy-kcal_100g': 190},
            },
            {
              'product_name': 'Sans calories',
              'nutriments': {},
            },
          ],
        }),
        200,
      );
    });

    final results = await OpenFoodFactsService(client: client).search('avocado');
    expect(results.length, 2);
    expect(results.first.name, 'Avocados');
    expect(results.first.calories, 190);
    expect(results.first.imageUrl, 'https://example.com/avocado.jpg');
    expect(results.last.name, 'Avocats');
    expect(results.last.calories, 200);
  });

  test('Throws on non-200 response', () async {
    final client = MockClient((_) async => Response('error', 503));
    await expectLater(
      OpenFoodFactsService(client: client).search('apple'),
      throwsException,
    );
  });

  test('Returns empty list for empty query without calling API', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return Response('{}', 200);
    });
    final results = await OpenFoodFactsService(client: client).search('  ');
    expect(results, isEmpty);
    expect(called, false);
  });

  testWidgets('Adding an online result updates checkmark and count immediately',
      (tester) async {
    final client = MockClient((_) async => Response(
          jsonEncode({
            'products': [
              {
                'product_name': 'Avocados Bio',
                'nutriments': {'energy-kcal_100g': 160},
              },
            ],
          }),
          200,
        ));
    final auth = AuthState();
    final users = UserState();
    final notifications = NotificationState();
    final wallet = WalletState(initialBalance: 0);

    await tester.pumpWidget(
      AppStateProvider(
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
          home: FridgeScreen(
            apiService: OpenFoodFactsService(client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'avocado');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Food Facts'));
    await tester.pumpAndSettle();

    expect(find.text('Avocados Bio'), findsOneWidget);
    expect(find.textContaining('7 aliments'), findsOneWidget);
    await tester.tap(find.text('Avocados Bio'));
    await tester.pumpAndSettle();

    expect(find.textContaining('8 aliments'), findsOneWidget);
    expect(find.text('Avocados Bio'), findsNWidgets(2));
  });
}
