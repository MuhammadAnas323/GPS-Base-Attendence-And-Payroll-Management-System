import 'package:geolocator/geolocator.dart';
import 'package:safe_device/safe_device.dart';


class LocationService {
  /// Checks if location services are enabled and permissions are granted
  Future<bool> checkPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Get current position with aggressive timeout and fallback
  Future<Position> getCurrentLocation() async {
    try {
      // 1. Try last known position first (fastest)
      Position? lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        // If last known is less than 2 minutes old, consider it enough
        final age = DateTime.now().difference(lastKnown.timestamp);
        if (age.inMinutes < 2) return lastKnown;
      }

      // 2. Request current position with short timeout
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5), // Even shorter timeout
      ).timeout(const Duration(seconds: 6), onTimeout: () async {
         // 3. Absolute fallback to last known if request hangs/times out
         if (lastKnown != null) return lastKnown;
         throw "Location request timed out. Please check GPS.";
      });
    } catch (e) {
      Position? fallback = await Geolocator.getLastKnownPosition();
      if (fallback != null) return fallback;
      rethrow;
    }
  }

  /// Checks if the user is using a fake/mock location
  Future<bool> isMockLocation({Position? position}) async {
    try {
      Position pos = position ?? await getCurrentLocation();
      return pos.isMocked;
    } catch (e) {
      return false;
    }
  }

  /// Calculate distance between two coordinates in meters
  double calculateDistance(double startLat, double startLng, double endLat, double endLng) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Check if user is within the allowed radius of a location
  bool isWithinRadius(double userLat, double userLng, double targetLat, double targetLng, double radius) {
    double distance = calculateDistance(userLat, userLng, targetLat, targetLng);
    return distance <= radius;
  }
}
