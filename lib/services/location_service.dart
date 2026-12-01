import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../models/visit_model.dart';

abstract interface class LocationGateway {
  Future<DeviceLocation> currentLocation();
}

class GeolocatorLocationService implements LocationGateway {
  @override
  Future<DeviceLocation> currentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(
        'Turn on location services to verify this visit.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Location permission is required to start a visit.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Allow location access in Settings to start a visit.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return DeviceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
      );
    } on TimeoutException {
      throw const LocationException(
        'Could not get a GPS fix in time. Move to an open area and retry.',
      );
    } on PlatformException catch (error) {
      throw LocationException(
        error.message ?? 'The device could not read its current location.',
      );
    }
  }
}

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}
