import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/fridge_item.dart';

class OpenFoodFactsService {
  final http.Client _client;
  static const String _baseUrl = 'https://world.openfoodfacts.org/cgi/search.pl';

  OpenFoodFactsService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<FridgeItem>> search(String query, {int limit = 8}) async {
    final term = query.trim();
    if (term.isEmpty) return [];

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'search_terms': term,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page_size': '$limit',
      'fields':
          'product_name,product_name_fr,nutriments,image_front_small_url',
    });

    final response = await _client
        .get(uri, headers: {'User-Agent': 'StepQuest/1.0 (EcoFood)'})
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw Exception('Open Food Facts HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map || decoded['products'] is! List) {
      throw const FormatException('Réponse Open Food Facts invalide');
    }

    final results = <FridgeItem>[];
    final seen = <String>{};
    for (final raw in decoded['products'] as List) {
      if (raw is! Map) continue;
      final name = (raw['product_name_fr'] ??
              raw['product_name'] ??
              '')
          .toString()
          .trim();
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      if (!seen.add(key)) continue;

      final calories = _extractCalories(raw['nutriments']);
      if (calories == null || calories <= 0) continue;
      final imageUrl = raw['image_front_small_url']?.toString();

      results.add(
        FridgeItem(
          name: name,
          calories: calories.round(),
          quantity: 1,
          imageUrl: (imageUrl != null && imageUrl.isNotEmpty) ? imageUrl : null,
        ),
      );
      if (results.length >= limit) break;
    }
    return results;
  }

  int? _extractCalories(Object? nutriments) {
    if (nutriments is! Map) return null;
    final direct = nutriments['energy-kcal_100g'] ?? nutriments['energy-kcal_value'];
    if (direct is num) return direct.toInt();
    final kj = nutriments['energy-kj_100g'] ?? nutriments['energy-kj_value'];
    if (kj is num) return (kj / 4.184).round();
    return null;
  }
}
