import 'package:cloud_functions/cloud_functions.dart';

import 'attendance_repository.dart';
import 'qr_attendance_models.dart';

typedef SubmitAttendanceCallable =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> payload);

Future<Map<String, dynamic>> _defaultSubmitCallable(
  Map<String, dynamic> payload,
) async {
  final callable = FirebaseFunctions.instance.httpsCallable('submitAttendance');
  final response = await callable.call<dynamic>(payload);
  final data = response.data;
  if (data is Map) {
    return Map<String, dynamic>.from(data);
  }
  throw const AttendanceSubmissionException(
    code: 'internal',
    message: 'Unexpected response from attendance service.',
  );
}

class FirebaseAttendanceRepository implements AttendanceRepository {
  FirebaseAttendanceRepository({SubmitAttendanceCallable? submitCallable})
    : _submitCallable = submitCallable ?? _defaultSubmitCallable;

  final SubmitAttendanceCallable _submitCallable;

  @override
  Future<AttendanceSubmissionResult> submitQrAttendance({
    required String rawQrToken,
    PhysicalLocationEvidence? locationEvidence,
  }) async {
    final parsed = ParsedQrToken.parse(rawQrToken);
    final payload = <String, dynamic>{
      'sessionId': parsed.sessionId,
      'qrToken': parsed.rawToken,
      if (locationEvidence != null)
        'locationEvidence': locationEvidence.toJson(),
    };

    try {
      final data = await _submitCallable(payload);
      return _parseResult(data, fallbackSessionId: parsed.sessionId);
    } on FirebaseFunctionsException catch (error) {
      final message = error.message ?? '';
      // Online sessions reject locationEvidence; retry once without location.
      if (locationEvidence != null &&
          error.code == 'invalid-argument' &&
          message.contains(
            'Online attendance does not accept precise physical location',
          )) {
        try {
          final retryData = await _submitCallable({
            'sessionId': parsed.sessionId,
            'qrToken': parsed.rawToken,
          });
          return _parseResult(retryData, fallbackSessionId: parsed.sessionId);
        } on FirebaseFunctionsException catch (retryError) {
          throw _mapException(retryError);
        }
      }
      throw _mapException(error);
    }
  }

  AttendanceSubmissionResult _parseResult(
    Map<String, dynamic> data, {
    required String fallbackSessionId,
  }) {
    final sessionId = data['sessionId'] is String
        ? data['sessionId'] as String
        : fallbackSessionId;
    final submissionStatus = data['submissionStatus'] is String
        ? data['submissionStatus'] as String
        : 'submitted';
    final locationStatus = data['locationEvidenceStatus'] is String
        ? data['locationEvidenceStatus'] as String
        : 'unavailable';
    return AttendanceSubmissionResult(
      sessionId: sessionId,
      submissionStatus: submissionStatus,
      locationEvidenceStatus: locationStatus,
    );
  }

  AttendanceSubmissionException _mapException(FirebaseFunctionsException error) {
    final serverMessage = error.message?.trim();
    final message = switch (error.code) {
      'unauthenticated' => 'Please sign in again to submit attendance.',
      'already-exists' =>
        serverMessage?.isNotEmpty == true
            ? serverMessage!
            : 'Attendance has already been submitted for this session.',
      'permission-denied' ||
      'failed-precondition' ||
      'not-found' ||
      'invalid-argument' =>
        serverMessage?.isNotEmpty == true
            ? serverMessage!
            : 'Unable to verify this attendance QR code.',
      _ => 'Unable to submit attendance right now. Please try again.',
    };
    return AttendanceSubmissionException(code: error.code, message: message);
  }
}
