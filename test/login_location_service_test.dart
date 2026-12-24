import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/services/login_location_service.dart';

void main() {
  group('LoginLocationService', () {
    test('arrondit les coordonnées à trois décimales', () {
      expect(LoginLocationService.roundCoordinate(48.85661), 48.857);
      expect(LoginLocationService.roundCoordinate(-1.23456), -1.235);
    });

    test('ne demande pas de biométrie sans position précédente', () {
      final current = LoginLocation(
        userId: 'user-1',
        latitude: 0,
        longitude: 1,
        createdAt: DateTime.utc(2026, 12, 24, 12),
      );

      expect(
        LoginLocationService.hasSuspiciousTravel(
          previous: null,
          current: current,
        ),
        isFalse,
      );
    });

    test('exige la biométrie uniquement au-delà des deux seuils', () {
      final previous = LoginLocation(
        userId: 'user-1',
        latitude: 0,
        longitude: 0,
        createdAt: DateTime.utc(2026, 12, 24, 12),
      );
      final current = LoginLocation(
        userId: 'user-1',
        latitude: 0,
        longitude: 1,
        createdAt: DateTime.utc(2026, 12, 24, 12, 5),
      );

      expect(
        LoginLocationService.hasSuspiciousTravel(
          previous: previous,
          current: current,
        ),
        isTrue,
      );
      expect(
        LoginLocationService.hasSuspiciousTravel(
          previous: previous,
          current: LoginLocation(
            userId: 'user-1',
            latitude: 0,
            longitude: 1,
            createdAt: DateTime.utc(2026, 12, 24, 13),
          ),
        ),
        isFalse,
      );
      expect(
        LoginLocationService.hasSuspiciousTravel(
          previous: previous,
          current: LoginLocation(
            userId: 'user-1',
            latitude: 0.1,
            longitude: 0,
            createdAt: DateTime.utc(2026, 12, 24, 12, 0, 1),
          ),
        ),
        isFalse,
      );
    });
  });
}
