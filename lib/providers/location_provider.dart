import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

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
    String place;
    try {
      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      final m = marks.first;
      place = [m.name, m.subLocality, m.locality]
          .where((s) => s != null && s.trim().isNotEmpty)
          .join(', ');
      if (place.trim().isEmpty) {
        place = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      }
    } catch (_) {
      place = '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
    }

    return LocationResult(
      place: place,
      verified: verified,
      lat: pos.latitude,
      lng: pos.longitude,
      distanceMeters: distance,
    );
  }
}

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

/// Live location for the home card (auto-fetches; refresh with ref.invalidate).
final currentLocationProvider = FutureProvider.autoDispose<LocationResult>((ref) {
  return ref.watch(locationServiceProvider).current();
});
