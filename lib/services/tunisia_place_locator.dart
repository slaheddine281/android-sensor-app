import 'dart:convert';

import 'package:flutter/services.dart';

import 'login_location_service.dart';

class TunisiaPlaceLocator {
  static const String assetPath = 'assets/geodata/tunisia_places.json';
  static const double maxDistanceKm = 30;

  static const double _minimumLatitude = 30;
  static const double _maximumLatitude = 38;
  static const double _minimumLongitude = 7;
  static const double _maximumLongitude = 12;

  final List<_Place> _places;

  TunisiaPlaceLocator._(this._places);

  static Future<TunisiaPlaceLocator> load() async {
    final source = await rootBundle.loadString(assetPath);
    return TunisiaPlaceLocator.fromJson(source);
  }

  factory TunisiaPlaceLocator.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! List) {
      throw const FormatException('La liste des lieux est invalide.');
    }

    final places = <_Place>[];
    for (final record in decoded) {
      if (record is! Map<String, dynamic>) {
        throw const FormatException('Un lieu est invalide.');
      }

      final name = record['name'];
      final latitude = record['latitude'];
      final longitude = record['longitude'];
      if (name is! String ||
          name.trim().isEmpty ||
          latitude is! num ||
          longitude is! num ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        throw const FormatException('Les données d’un lieu sont invalides.');
      }

      places.add(
        _Place(
          name: name,
          latitude: latitude.toDouble(),
          longitude: longitude.toDouble(),
        ),
      );
    }

    if (places.isEmpty) {
      throw const FormatException('Aucun lieu hors ligne disponible.');
    }
    return TunisiaPlaceLocator._(List.unmodifiable(places));
  }

  String? findNearestPlaceName(double latitude, double longitude) {
    if (latitude < _minimumLatitude ||
        latitude > _maximumLatitude ||
        longitude < _minimumLongitude ||
        longitude > _maximumLongitude) {
      return null;
    }

    _Place? nearest;
    var shortestDistance = double.infinity;
    for (final place in _places) {
      final distance = LoginLocationService.distanceKm(
        latitude,
        longitude,
        place.latitude,
        place.longitude,
      );
      if (distance < shortestDistance) {
        nearest = place;
        shortestDistance = distance;
      }
    }

    if (shortestDistance > maxDistanceKm) return null;
    return nearest?.name;
  }
}

class _Place {
  final String name;
  final double latitude;
  final double longitude;

  const _Place({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}
