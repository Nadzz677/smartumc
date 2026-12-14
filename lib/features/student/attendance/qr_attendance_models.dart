import 'dart:convert';

class ParsedQrToken {
  const ParsedQrToken({
    required this.rawToken,
    required this.sessionId,
    required this.qrMode,
  });

  final String rawToken;
  final String sessionId;
  final String qrMode;

  /// Parses a signed SmartUMC QR token (`<base64urlPayload>.<signature>`)
  /// without inspecting or verifying server signing secrets on the client.
  static ParsedQrToken parse(String raw) {
    final token = raw.trim();
    if (token.isEmpty || token.length > 2048) {
      throw const FormatException(
        'This QR code is not a valid SmartUMC attendance code.',
      );
    }
    final parts = token.split('.');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      throw const FormatException(
        'This QR code is not a valid SmartUMC attendance code.',
      );
    }

    final Object? decoded;
    try {
      final normalized = base64Url.normalize(parts[0]);
      final jsonText = utf8.decode(base64Url.decode(normalized));
      decoded = jsonDecode(jsonText);
    } on FormatException {
      throw const FormatException(
        'This QR code is not a valid SmartUMC attendance code.',
      );
    }

    if (decoded is! Map) {
      throw const FormatException(
        'This QR code is not a valid SmartUMC attendance code.',
      );
    }

    final version = decoded['v'];
    final sessionId = decoded['sid'];
    final mode = decoded['mode'];
    if (version != 1 ||
        sessionId is! String ||
        sessionId.trim().isEmpty ||
        sessionId.contains('/') ||
        (mode != 'static' && mode != 'dynamic')) {
      throw const FormatException(
        'This QR code is not a valid SmartUMC attendance code.',
      );
    }

    return ParsedQrToken(
      rawToken: token,
      sessionId: sessionId.trim(),
      qrMode: mode as String,
    );
  }
}

enum PhysicalLocationStatus {
  captured('captured'),
  notOpened('not_opened'),
  permissionDenied('permission_denied'),
  unavailable('unavailable'),
  unreliable('unreliable');

  const PhysicalLocationStatus(this.wireValue);
  final String wireValue;
}

class PhysicalLocationEvidence {
  const PhysicalLocationEvidence._({
    required this.status,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.capturedAt,
  });

  const PhysicalLocationEvidence.captured({
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required int capturedAt,
  }) : this._(
         status: PhysicalLocationStatus.captured,
         latitude: latitude,
         longitude: longitude,
         accuracyMeters: accuracyMeters,
         capturedAt: capturedAt,
       );

  const PhysicalLocationEvidence.notOpened()
    : this._(status: PhysicalLocationStatus.notOpened);

  const PhysicalLocationEvidence.permissionDenied()
    : this._(status: PhysicalLocationStatus.permissionDenied);

  const PhysicalLocationEvidence.unavailable()
    : this._(status: PhysicalLocationStatus.unavailable);

  const PhysicalLocationEvidence.unreliable({
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    int? capturedAt,
  }) : this._(
         status: PhysicalLocationStatus.unreliable,
         latitude: latitude,
         longitude: longitude,
         accuracyMeters: accuracyMeters,
         capturedAt: capturedAt,
       );

  final PhysicalLocationStatus status;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final int? capturedAt;

  Map<String, dynamic> toJson() {
    final hasCoordinates =
        (status == PhysicalLocationStatus.captured ||
            status == PhysicalLocationStatus.unreliable) &&
        latitude != null &&
        longitude != null &&
        accuracyMeters != null &&
        capturedAt != null;

    return <String, dynamic>{
      'status': status.wireValue,
      if (hasCoordinates) ...{
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
        'capturedAt': capturedAt,
      },
    };
  }
}

class AttendanceSubmissionResult {
  const AttendanceSubmissionResult({
    required this.sessionId,
    required this.submissionStatus,
    required this.locationEvidenceStatus,
  });

  final String sessionId;
  final String submissionStatus;
  final String locationEvidenceStatus;
}

class AttendanceSubmissionException implements Exception {
  const AttendanceSubmissionException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() => 'AttendanceSubmissionException($code): $message';
}
