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

class StudentAttendanceHistorySummary {
  const StudentAttendanceHistorySummary({
    required this.verifiedCount,
    required this.unverifiedCount,
    required this.missingCount,
  });

  final int verifiedCount;
  final int unverifiedCount;
  final int missingCount;
}

class StudentAttendanceHistoryRecord {
  const StudentAttendanceHistoryRecord({
    required this.sessionId,
    required this.courseName,
    required this.classDate,
    required this.startTime,
    required this.endTime,
    required this.venue,
    required this.submissionStatus,
    this.courseCode,
    this.displayIndicator,
    this.scanAt,
  });

  final String sessionId;
  final String? courseCode;
  final String courseName;
  final String classDate;
  final String startTime;
  final String endTime;
  final String venue;
  final String submissionStatus;
  final String? displayIndicator;
  final String? scanAt;

  factory StudentAttendanceHistoryRecord.fromMap(Map<String, dynamic> map) {
    return StudentAttendanceHistoryRecord(
      sessionId: (map['sessionId'] as String?) ?? '',
      courseCode: map['courseCode'] as String?,
      courseName: (map['courseName'] as String?) ?? 'Course',
      classDate: (map['classDate'] as String?) ?? '',
      startTime: (map['startTime'] as String?) ?? '',
      endTime: (map['endTime'] as String?) ?? '',
      venue: (map['venue'] as String?) ?? '',
      submissionStatus: (map['submissionStatus'] as String?) ?? 'submitted',
      displayIndicator: map['displayIndicator'] as String?,
      scanAt: map['scanAt'] as String?,
    );
  }
}

class StudentAttendanceHistoryResult {
  const StudentAttendanceHistoryResult({
    required this.summary,
    required this.records,
  });

  const StudentAttendanceHistoryResult.empty()
    : summary = const StudentAttendanceHistorySummary(
        verifiedCount: 0,
        unverifiedCount: 0,
        missingCount: 0,
      ),
      records = const [];

  final StudentAttendanceHistorySummary summary;
  final List<StudentAttendanceHistoryRecord> records;
}
