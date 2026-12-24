import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/supabase_constants.dart';

enum LoginLocationStatus {
  recorded,
  noActiveSession,
  permissionDenied,
  locationServiceDisabled,
  unavailable,
}

class LoginLocation {
  final String userId;
  final double latitude;
  final double longitude;
  final DateTime createdAt;

  const LoginLocation({
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
  });

  factory LoginLocation.fromMap(Map<String, dynamic> map) {
    return LoginLocation(
      userId: map['user_id'].toString(),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at'].toString()).toUtc(),
    );
  }
}

class LoginLocationResult {
  final LoginLocationStatus status;
  final LoginLocation? location;
  final bool requiresBiometric;
  final String? errorMessage;

  const LoginLocationResult({
    required this.status,
    this.location,
    this.requiresBiometric = false,
    this.errorMessage,
  });
}

class LoginLocationService {
  static const double suspiciousDistanceKm = 50;
  static const double suspiciousSpeedKmh = 900;
  static const int coordinateDecimalPlaces = 3;

  final SupabaseClient? _providedClient;

  LoginLocationService({SupabaseClient? client}) : _providedClient = client;

  SupabaseClient? get _client => _providedClient ?? SupabaseConstants.client;

  Future<LoginLocationResult> recordCurrentLogin() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return const LoginLocationResult(
        status: LoginLocationStatus.noActiveSession,
      );
    }

    final positionResult = await _getPosition();
    if (positionResult.position == null) {
      return LoginLocationResult(
        status: positionResult.status,
        errorMessage: positionResult.error,
      );
    }

    final previousRow = await client
        .from(SupabaseConstants.loginLocationsTable)
        .select('user_id, latitude, longitude, created_at')
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    final previous = previousRow == null
        ? null
        : LoginLocation.fromMap(previousRow);
    final latitude = roundCoordinate(positionResult.position!.latitude);
    final longitude = roundCoordinate(positionResult.position!.longitude);

    final insertedRow = await client
        .from(SupabaseConstants.loginLocationsTable)
        .insert({
          'user_id': user.id,
          'latitude': latitude,
          'longitude': longitude,
        })
        .select('user_id, latitude, longitude, created_at')
        .single();
    final location = LoginLocation.fromMap(insertedRow);

    return LoginLocationResult(
      status: LoginLocationStatus.recorded,
      location: location,
      requiresBiometric: hasSuspiciousTravel(
        previous: previous,
        current: location,
      ),
    );
  }

  Future<List<LoginLocation>> getRecentLogins() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return const [];

    final rows = await client
        .from(SupabaseConstants.loginLocationsTable)
        .select('user_id, latitude, longitude, created_at')
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(10);

    return (rows as List)
        .map(
          (row) => LoginLocation.fromMap(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  Future<({
    Position? position,
    LoginLocationStatus status,
    String? error,
  })>
      _getPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return (
          position: null,
          status: LoginLocationStatus.locationServiceDisabled,
          error: null,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        // Le refus GPS laisse la connexion continuer sans créer d'historique.
        return (
          position: null,
          status: LoginLocationStatus.permissionDenied,
          error: null,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (
        position: position,
        status: LoginLocationStatus.recorded,
        error: null,
      );
    } on LocationServiceDisabledException {
      return (
        position: null,
        status: LoginLocationStatus.locationServiceDisabled,
        error: null,
      );
    } on TimeoutException catch (error, stackTrace) {
      debugPrint('Délai dépassé lors de la lecture GPS : $error\n$stackTrace');
      return (
        position: null,
        status: LoginLocationStatus.unavailable,
        error: error.toString(),
      );
    } on PermissionDefinitionsNotFoundException catch (error, stackTrace) {
      debugPrint('Permissions GPS absentes : $error\n$stackTrace');
      return (
        position: null,
        status: LoginLocationStatus.unavailable,
        error: error.toString(),
      );
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Erreur de plateforme GPS : $error\n$stackTrace');
      return (
        position: null,
        status: LoginLocationStatus.unavailable,
        error: error.message ?? error.code,
      );
    }
  }

  static double roundCoordinate(double value) {
    final factor = math.pow(10, coordinateDecimalPlaces);
    return (value * factor).round() / factor;
  }

  static bool hasSuspiciousTravel({
    required LoginLocation? previous,
    required LoginLocation current,
  }) {
    if (previous == null) return false;

    final distance = distanceKm(
      previous.latitude,
      previous.longitude,
      current.latitude,
      current.longitude,
    );
    final elapsedMicroseconds =
        current.createdAt.difference(previous.createdAt).inMicroseconds;
    // Deux horaires identiques impliquent une vitesse indéterminable, donc suspecte.
    final speedKmh = elapsedMicroseconds <= 0
        ? double.infinity
        : distance * Duration.microsecondsPerHour / elapsedMicroseconds;

    return distance > suspiciousDistanceKm && speedKmh > suspiciousSpeedKmh;
  }

  static double distanceKm(
    double latitude1,
    double longitude1,
    double latitude2,
    double longitude2,
  ) {
    const earthRadiusKm = 6371.0088;
    double radians(double degrees) => degrees * math.pi / 180;

    final latitudeDelta = radians(latitude2 - latitude1);
    final longitudeDelta = radians(longitude2 - longitude1);
    final haversine = math.pow(math.sin(latitudeDelta / 2), 2) +
        math.cos(radians(latitude1)) *
            math.cos(radians(latitude2)) *
            math.pow(math.sin(longitudeDelta / 2), 2);
    final boundedHaversine = haversine.clamp(0.0, 1.0);

    return 2 *
        earthRadiusKm *
        math.asin(math.sqrt(boundedHaversine.toDouble()));
  }
}
