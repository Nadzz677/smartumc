import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/attendance/attendance_location_service.dart';
import 'package:smartumc/features/student/attendance/attendance_repository.dart';
import 'package:smartumc/features/student/attendance/firebase_attendance_repository.dart';
import 'package:smartumc/features/student/attendance/qr_attendance_models.dart';
import 'package:smartumc/features/student/attendance/qr_scanner_screen.dart';

String _syntheticToken({
  String sid = 'session-2026-01',
  String mode = 'dynamic',
  int v = 1,
  int? bucket = 29500000,
}) {
  final payload = <String, dynamic>{
    'v': v,
    'sid': sid,
    'mode': mode,
    'bucket': ?bucket,
  };
  final encoded = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  return '$encoded.syntheticSignaturePart';
}

class _StubLocationService implements AttendanceLocationService {
  LocationAccessState accessState = LocationAccessState.denied;
  LocationAccessState requestedResult = LocationAccessState.ready;
  PhysicalLocationEvidence evidence = const PhysicalLocationEvidence.captured(
    latitude: 4.7731,
    longitude: 100.9412,
    accuracyMeters: 12.0,
    capturedAt: 1760000000000,
  );

  @override
  Future<LocationAccessState> checkAccessState() async => accessState;

  @override
  Future<LocationAccessState> requestAccess() async {
    accessState = requestedResult;
    return accessState;
  }

  @override
  Future<PhysicalLocationEvidence> collectPhysicalEvidence() async => evidence;
}

class _StubAttendanceRepository implements AttendanceRepository {
  final List<({String token, PhysicalLocationEvidence? evidence})> calls = [];
  Object? failure;
  AttendanceSubmissionResult result = const AttendanceSubmissionResult(
    sessionId: 'session-2026-01',
    submissionStatus: 'submitted',
    locationEvidenceStatus: 'captured',
  );

  @override
  Future<StudentAttendanceHistoryResult> getStudentAttendanceHistory({
    String? semesterId,
  }) async => const StudentAttendanceHistoryResult.empty();

  @override
  Future<AttendanceSubmissionResult> submitQrAttendance({
    required String rawQrToken,
    PhysicalLocationEvidence? locationEvidence,
  }) async {
    calls.add((token: rawQrToken, evidence: locationEvidence));
    if (failure != null) throw failure!;
    return result;
  }
}

void main() {
  group('ParsedQrToken', () {
    test('parses valid static and dynamic SmartUMC QR tokens', () {
      final dynamicToken = _syntheticToken(sid: 'sess-abc', mode: 'dynamic');
      final parsedDynamic = ParsedQrToken.parse(dynamicToken);
      expect(parsedDynamic.sessionId, 'sess-abc');
      expect(parsedDynamic.qrMode, 'dynamic');

      final staticToken = _syntheticToken(
        sid: 'sess-xyz',
        mode: 'static',
        bucket: null,
      );
      final parsedStatic = ParsedQrToken.parse(staticToken);
      expect(parsedStatic.sessionId, 'sess-xyz');
      expect(parsedStatic.qrMode, 'static');
    });

    test('rejects malformed or non-SmartUMC QR payloads', () {
      expect(() => ParsedQrToken.parse(''), throwsFormatException);
      expect(
        () => ParsedQrToken.parse('https://example.com'),
        throwsFormatException,
      );
      expect(
        () => ParsedQrToken.parse(_syntheticToken(v: 2)),
        throwsFormatException,
      );
      expect(
        () => ParsedQrToken.parse(_syntheticToken(sid: 'bad/id')),
        throwsFormatException,
      );
      expect(
        () => ParsedQrToken.parse(_syntheticToken(mode: 'invalid')),
        throwsFormatException,
      );
    });
  });

  group('PhysicalLocationEvidence', () {
    test('includes coordinates for captured and omits them for denied', () {
      const captured = PhysicalLocationEvidence.captured(
        latitude: 4.7731,
        longitude: 100.9412,
        accuracyMeters: 8.5,
        capturedAt: 1760000000000,
      );
      expect(captured.toJson(), {
        'status': 'captured',
        'latitude': 4.7731,
        'longitude': 100.9412,
        'accuracyMeters': 8.5,
        'capturedAt': 1760000000000,
      });

      const denied = PhysicalLocationEvidence.permissionDenied();
      expect(denied.toJson(), {'status': 'permission_denied'});
    });
  });

  group('FirebaseAttendanceRepository', () {
    test('retries without locationEvidence when session is online', () async {
      final sentPayloads = <Map<String, dynamic>>[];
      var attempt = 0;

      final repo = FirebaseAttendanceRepository(
        submitCallable: (payload) async {
          sentPayloads.add(payload);
          attempt += 1;
          if (attempt == 1) {
            throw FirebaseFunctionsException(
              code: 'invalid-argument',
              message:
                  'Online attendance does not accept precise physical location.',
            );
          }
          return {
            'sessionId': 'session-2026-01',
            'submissionStatus': 'submitted',
            'locationEvidenceStatus': 'not_required',
          };
        },
      );

      final outcome = await repo.submitQrAttendance(
        rawQrToken: _syntheticToken(),
        locationEvidence: const PhysicalLocationEvidence.permissionDenied(),
      );

      expect(sentPayloads, hasLength(2));
      expect(sentPayloads[0].containsKey('locationEvidence'), isTrue);
      expect(sentPayloads[1].containsKey('locationEvidence'), isFalse);
      expect(outcome.locationEvidenceStatus, 'not_required');
    });

    test('maps FirebaseFunctionsException into AttendanceSubmissionException', () async {
      final repo = FirebaseAttendanceRepository(
        submitCallable: (_) async {
          throw FirebaseFunctionsException(
            code: 'already-exists',
            message: 'Attendance has already been submitted for this session.',
          );
        },
      );

      expect(
        () => repo.submitQrAttendance(rawQrToken: _syntheticToken()),
        throwsA(
          isA<AttendanceSubmissionException>()
              .having((e) => e.code, 'code', 'already-exists')
              .having(
                (e) => e.message,
                'message',
                'Attendance has already been submitted for this session.',
              ),
        ),
      );
    });
  });

  group('QrScannerScreen', () {
    Future<void> pumpScanner(
      WidgetTester tester, {
      required _StubAttendanceRepository repo,
      required _StubLocationService location,
      required void Function(ValueChanged<String> onDetect) onCameraReady,
      Size size = const Size(393, 852),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: QrScannerScreen(
            attendanceRepository: repo,
            locationService: location,
            cameraBuilder: (_, onDetected) {
              onCameraReady(onDetected);
              return const ColoredBox(color: Color(0xFFF1F5F9));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('requests location permission from pill and submits scanned QR', (
      tester,
    ) async {
      final repo = _StubAttendanceRepository();
      final location = _StubLocationService();
      late ValueChanged<String> triggerScan;

      await pumpScanner(
        tester,
        repo: repo,
        location: location,
        onCameraReady: (fn) => triggerScan = fn,
      );

      expect(find.text('QR Scanner'), findsOneWidget);
      expect(find.text('Align QR code within frame'), findsOneWidget);
      expect(find.text('Location permission required'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('qr-location-indicator')));
      await tester.pumpAndSettle();
      expect(find.text('Location access ready'), findsOneWidget);

      triggerScan(_syntheticToken());
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));
      expect(find.text('Attendance Recorded'), findsOneWidget);
      expect(
        find.text('Attendance recorded with location verified.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('qr-outcome-action')));
      await tester.pumpAndSettle();
      expect(find.text('Attendance Recorded'), findsNothing);
    });

    testWidgets('does not block submission when location permission is denied', (
      tester,
    ) async {
      final repo = _StubAttendanceRepository()
        ..result = const AttendanceSubmissionResult(
          sessionId: 'session-2026-01',
          submissionStatus: 'submitted',
          locationEvidenceStatus: 'permission_denied',
        );
      final location = _StubLocationService()
        ..accessState = LocationAccessState.deniedForever
        ..evidence = const PhysicalLocationEvidence.permissionDenied();
      late ValueChanged<String> triggerScan;

      await pumpScanner(
        tester,
        repo: repo,
        location: location,
        onCameraReady: (fn) => triggerScan = fn,
      );

      expect(find.text('Location denied · scan still allowed'), findsOneWidget);
      triggerScan(_syntheticToken());
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));
      expect(
        repo.calls.first.evidence?.status,
        PhysicalLocationStatus.permissionDenied,
      );
      expect(find.text('Attendance Recorded'), findsOneWidget);
    });

    testWidgets('rejects invalid non-SmartUMC QR and shows backend error cleanly', (
      tester,
    ) async {
      final repo = _StubAttendanceRepository();
      final location = _StubLocationService();
      late ValueChanged<String> triggerScan;

      await pumpScanner(
        tester,
        repo: repo,
        location: location,
        onCameraReady: (fn) => triggerScan = fn,
      );

      triggerScan('not-a-smartumc-qr');
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      expect(find.text('Invalid QR Code'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('qr-outcome-action')));
      await tester.pumpAndSettle();

      repo.failure = const AttendanceSubmissionException(
        code: 'already-exists',
        message: 'Attendance has already been submitted for this session.',
      );
      triggerScan(_syntheticToken());
      await tester.pumpAndSettle();
      expect(find.text('Already Submitted'), findsOneWidget);
      expect(find.text('Scan Again'), findsOneWidget);
    });

    testWidgets('remains overflow-free on a narrow 320x640 viewport', (
      tester,
    ) async {
      await pumpScanner(
        tester,
        repo: _StubAttendanceRepository(),
        location: _StubLocationService(),
        onCameraReady: (_) {},
        size: const Size(320, 640),
      );
      expect(find.text('Align QR code within frame'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
