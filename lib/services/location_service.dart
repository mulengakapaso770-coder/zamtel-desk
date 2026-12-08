import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../core/utils.dart';

class LocationFix {
  final double lat, lng, accuracy;
  final String plusCode;
  final String label; // "F68X+4HP, Lusaka"
  const LocationFix(this.lat, this.lng, this.accuracy, this.plusCode, this.label);
}

class LocationException implements Exception {
  final String message;
  LocationException(this.message);
  @override
  String toString() => message;
}

class LocationService {
  final _geocoding = Geocoding();

  Future<LocationFix> getFix() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException('Location services are turned off.');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      throw LocationException('Location permission was denied.');
    }
    final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15)));
    final code = shortPlusCode(pos.latitude, pos.longitude);
    var place = '';
    try {
      final marks = await _geocoding
          .placemarkFromCoordinates(pos.latitude, pos.longitude)
          .timeout(const Duration(seconds: 6));
      if (marks.isNotEmpty) {
        place = (marks.first.locality?.isNotEmpty ?? false)
            ? marks.first.locality!
            : (marks.first.subAdministrativeArea ?? '');
      }
    } catch (_) {}
    return LocationFix(pos.latitude, pos.longitude, pos.accuracy, code,
        place.isEmpty ? code : '$code, $place');
  }
}
