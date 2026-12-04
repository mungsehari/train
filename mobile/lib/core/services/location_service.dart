import 'package:geolocator/geolocator.dart';

enum LocationFailure { servicesOff, denied, deniedForever, unavailable }

class LocationException implements Exception {
  LocationException(this.failure);
  final LocationFailure failure;
}

class LocationService {
  /// Current position, or throws [LocationException].
  Future<Position> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw LocationException(LocationFailure.servicesOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw LocationException(LocationFailure.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        throw LocationException(LocationFailure.deniedForever);
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } on LocationException {
      rethrow;
    } catch (_) {
      throw LocationException(LocationFailure.unavailable);
    }
  }
}
