import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';

/// Result of a location lookup at check-in / on the home card.
class LocationResult {
  final String place; // human-readable place name
  final bool verified; // within the office geofence
  final double lat;
  final double lng;
  final double distanceMeters;

  const LocationResult({
    required this.place,
    required this.verified,
    required this.lat,
    required this.lng,
    required this.distanceMeters,
  });
}

class LocationService {
  /// Requests permission, gets a GPS fix, reverse-geocodes it, and checks
  /// whether it falls inside the office radius.
  Future<LocationResult> current() async {
    // 1) Services + permission.
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw 'Location services are off. Enable them in Settings.';
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      throw 'Location permission denied.';
    }

    // 2) GPS fix.
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    // 3) Geofence check.
    final distance = Geolocator.distanceBetween(
      AppConstants.officeLat, AppConstants.officeLng, pos.latitude, pos.longitude);
    final verified = distance <= AppConstants.officeRadiusMeters;

    // 4) Reverse-geocode to a friendly place name (best-effort).
    final place = kIsWeb
        ? await _reverseGeocodeWeb(pos.latitude, pos.longitude)
        : await _reverseGeocodeNative(pos.latitude, pos.longitude);

    return LocationResult(
      place: place,
      verified: verified,
      lat: pos.latitude,
      lng: pos.longitude,
      distanceMeters: distance,
    );
  }

  static String _coordsFallback(double lat, double lng) =>
      '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';

  /// Uses the platform `geocoding` plugin (Android/iOS/macOS). Not available on web.
  Future<String> _reverseGeocodeNative(double lat, double lng) async {
    try {
      final marks = await placemarkFromCoordinates(lat, lng);
      final m = marks.first;
      final place = [m.name, m.subLocality, m.locality]
          .where((s) => s != null && s.trim().isNotEmpty)
          .join(', ');
      return place.trim().isEmpty ? _coordsFallback(lat, lng) : place;
    } catch (_) {
      return _coordsFallback(lat, lng);
    }
  }

  /// The `geocoding` plugin has no web implementation, so on web we call
  /// OpenStreetMap's Nominatim reverse-geocoding API instead.
  Future<String> _reverseGeocodeWeb(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': '$lat',
        'lon': '$lng',
        'format': 'jsonv2',
        'zoom': '16',
      });
      final res = await http
          .get(uri, headers: {'Accept-Language': 'en'})
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return _coordsFallback(lat, lng);

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final addr = body['address'] as Map<String, dynamic>?;
      final place = [
        addr?['road'],
        addr?['suburb'] ?? addr?['neighbourhood'],
        addr?['city'] ?? addr?['town'] ?? addr?['village'],
      ]
          .where((s) => s is String && s.trim().isNotEmpty)
          .cast<String>()
          .join(', ');
      if (place.isNotEmpty) return place;

      final display = body['display_name'];
      return display is String && display.trim().isNotEmpty
          ? display
          : _coordsFallback(lat, lng);
    } catch (_) {
      return _coordsFallback(lat, lng);
    }
  }
}

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

/// Live location for the home card (auto-fetches; refresh with ref.invalidate).
final currentLocationProvider = FutureProvider.autoDispose<LocationResult>((ref) {
  return ref.watch(locationServiceProvider).current();
});
