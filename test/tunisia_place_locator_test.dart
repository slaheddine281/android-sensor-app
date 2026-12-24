import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/services/tunisia_place_locator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TunisiaPlaceLocator', () {
    final locator = TunisiaPlaceLocator.fromJson(
      '[{"name":"Tunis","latitude":36.8,"longitude":10.18},'
      '{"name":"Sousse","latitude":35.83,"longitude":10.64}]',
    );

    test('retourne le lieu le plus proche en Tunisie', () {
      expect(locator.findNearestPlaceName(36.801, 10.181), 'Tunis');
    });

    test('ne retourne aucun nom hors de la zone couverte', () {
      expect(locator.findNearestPlaceName(33.0, 11.0), isNull);
      expect(locator.findNearestPlaceName(48.8566, 2.3522), isNull);
    });

    test(
      'charge les localités tunisiennes embarquées dans l’application',
      () async {
        final bundledLocator = await TunisiaPlaceLocator.load();

        expect(bundledLocator.findNearestPlaceName(36.8, 10.18), isNotNull);
      },
    );
  });
}
