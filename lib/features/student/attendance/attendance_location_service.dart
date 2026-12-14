import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import 'qr_attendance_models.dart';

enum LocationAccessState {
  unknown,
  ready,
  serviceDisabled,
  denied,
  deniedForever,
}

abstract interface class AttendanceLocationService {
  Future<LocationAccessState> checkAccessState();
  Future<LocationAccessState> requestAccess();
  Future<PhysicalLocationEvidence> collectPhysicalEvidence();
}

class GeolocatorAttendanceLocationService implements AttendanceLocationService {
  const GeolocatorAttendanceLocationService();

  @override
  Future<LocationAccessState> checkAccessState() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return LocationAccessState.serviceDisabled;
      final permission = await Geolocator.checkPermission();
      return _mapPermission(permission);
    } catch (_) {
      return LocationAccessState.unknown;
    }
  }

  @override
  Future<LocationAccessState> requestAccess() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return LocationAccessState.serviceDisabled;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return _mapPermission(permission);
    } catch (_) {
      return LocationAccessState.unknown;
    }
  }

  @override
  Future<PhysicalLocationEvidence> collectPhysicalEvidence() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const PhysicalLocationEvidence.unavailable();
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const PhysicalLocationEvidence.permissionDenied();
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          !position.accuracy.isFinite ||
          position.accuracy < 0) {
        return const PhysicalLocationEvidence.unavailable();
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final rawCapturedMs = position.timestamp.millisecondsSinceEpoch;
      final capturedMs = math.max(0, math.min(rawCapturedMs, nowMs));

      return PhysicalLocationEvidence.captured(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        capturedAt: capturedMs,
      );
    } on TimeoutException {
      return const PhysicalLocationEvidence.unavailable();
    } catch (_) {
      return const PhysicalLocationEvidence.unavailable();
    }
  }

  LocationAccessState _mapPermission(LocationPermission permission) {
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccessState.ready,
      LocationPermission.denied => LocationAccessState.denied,
      LocationPermission.deniedForever => LocationAccessState.deniedForever,
      LocationPermission.unableToDetermine => LocationAccessState.unknown,
    };
  }
}
