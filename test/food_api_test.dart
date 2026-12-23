import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:stepquest/features/food/services/open_food_facts_service.dart';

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
}
