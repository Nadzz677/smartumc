import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../../core/firebase/smartumc_callable.dart';
import 'student_portal_models.dart';

/// Live data contract connecting the Student mobile app to Firestore streams
/// (bulletins, calendar events, academic results, profile, support tickets)
/// and the `submitSupportTicket` Cloud Function.
abstract interface class StudentPortalRepository {
  Stream<List<StudentBulletin>> watchPublishedBulletins();
  Future<StudentBulletinAttachment?> getBulletinAttachment(String bulletinId);
  Stream<List<StudentCalendarEvent>> watchPublishedCalendarEvents();
  Stream<List<StudentAcademicResult>> watchPublishedResults(String studentUid);
  Stream<StudentProfileDetails?> watchStudentProfile(String studentUid);
  Stream<List<StudentSupportTicket>> watchSupportTickets(String studentUid);
  Future<String> submitSupportTicket({
    required String subject,
    required String description,
    required String category,
    String priority = 'normal',
  });
}

/// Keeps a single Firestore snapshot listener warm and replays the latest value
/// immediately to every new listener so switching screens renders on frame 1
/// with zero loading spinner flicker while still streaming live updates.
class _ReplayStreamCache<T> {
  _ReplayStreamCache(this._sourceFactory);

  final Stream<T> Function() _sourceFactory;
  StreamSubscription<T>? _sourceSub;
  final Set<MultiStreamController<T>> _listeners = {};
  bool _hasValue = false;
  late T _latestValue;
  Object? _lastError;

  void warm() {
    if (_sourceSub != null) return;
    _sourceSub = _sourceFactory().listen(
      (value) {
        _hasValue = true;
        _latestValue = value;
        _lastError = null;
        for (final listener in List<MultiStreamController<T>>.of(_listeners)) {
          if (!listener.isClosed) {
            listener.add(value);
          }
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _lastError = error;
        for (final listener in List<MultiStreamController<T>>.of(_listeners)) {
          if (!listener.isClosed) {
            listener.addError(error, stackTrace);
          }
        }
      },
    );
  }

  Stream<T> stream() {
    warm();
    return Stream<T>.multi((controller) {
      if (_hasValue) {
        controller.add(_latestValue);
      } else if (_lastError != null) {
        controller.addError(_lastError!);
      }
      _listeners.add(controller);
      controller.onCancel = () {
        _listeners.remove(controller);
      };
    });
  }

  void dispose() {
    _sourceSub?.cancel();
    _sourceSub = null;
    for (final listener in List<MultiStreamController<T>>.of(_listeners)) {
      if (!listener.isClosed) {
        listener.close();
      }
    }
    _listeners.clear();
  }
}

class FirebaseStudentPortalRepository implements StudentPortalRepository {
  FirebaseStudentPortalRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestoreOverride = firestore,
       _functionsOverride = functions;

  final FirebaseFirestore? _firestoreOverride;
  final FirebaseFunctions? _functionsOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseFunctions get _functions =>
      _functionsOverride ?? FirebaseFunctions.instance;

  _ReplayStreamCache<List<StudentBulletin>>? _bulletinsCache;
  _ReplayStreamCache<List<StudentCalendarEvent>>? _calendarCache;
  final Map<String, _ReplayStreamCache<List<StudentAcademicResult>>>
  _resultsCache = {};
  final Map<String, _ReplayStreamCache<StudentProfileDetails?>> _profileCache =
      {};
  final Map<String, _ReplayStreamCache<List<StudentSupportTicket>>>
  _ticketsCache = {};
  final Map<String, StudentBulletinAttachment?> _attachmentCache = {};

  /// Starts live Firestore listeners immediately upon sign-in so every student
  /// tab and sub-page renders instantly without a waiting spinner.
  void prewarm(String studentUid) {
    _bulletins().warm();
    _calendar().warm();
    if (studentUid.trim().isNotEmpty) {
      _profile(studentUid).warm();
      _results(studentUid).warm();
      _tickets(studentUid).warm();
    }
  }

  void dispose() {
    _bulletinsCache?.dispose();
    _calendarCache?.dispose();
    for (final c in _resultsCache.values) {
      c.dispose();
    }
    for (final c in _profileCache.values) {
      c.dispose();
    }
    for (final c in _ticketsCache.values) {
      c.dispose();
    }
    _resultsCache.clear();
    _profileCache.clear();
    _ticketsCache.clear();
    _attachmentCache.clear();
  }

  _ReplayStreamCache<List<StudentBulletin>> _bulletins() {
    return _bulletinsCache ??= _ReplayStreamCache(() {
      return _firestore
          .collection('bulletins')
          .where('status', isEqualTo: 'published')
          .snapshots()
          .map((snap) {
            final items = snap.docs
                .map((doc) => StudentBulletin.fromMap(doc.id, doc.data()))
                .toList();
            items.sort(
              (a, b) => (b.publishDate ?? '').compareTo(a.publishDate ?? ''),
            );
            return items;
          });
    });
  }

  _ReplayStreamCache<List<StudentCalendarEvent>> _calendar() {
    return _calendarCache ??= _ReplayStreamCache(() {
      return _firestore
          .collection('calendarEvents')
          .where('status', isEqualTo: 'published')
          .snapshots()
          .map((snap) {
            final items = snap.docs
                .map((doc) => StudentCalendarEvent.fromMap(doc.id, doc.data()))
                .toList();
            items.sort((a, b) => a.startDate.compareTo(b.startDate));
            return items;
          });
    });
  }

  _ReplayStreamCache<List<StudentAcademicResult>> _results(String studentUid) {
    return _resultsCache.putIfAbsent(studentUid, () {
      return _ReplayStreamCache(() {
        return _firestore
            .collection('academicResults')
            .where('studentUid', isEqualTo: studentUid)
            .where('status', isEqualTo: 'published')
            .snapshots()
            .map((snap) {
              final items = snap.docs
                  .map(
                    (doc) => StudentAcademicResult.fromMap(doc.id, doc.data()),
                  )
                  .toList();
              items.sort((a, b) {
                final semCmp = b.semesterId.compareTo(a.semesterId);
                if (semCmp != 0) return semCmp;
                return (a.courseCode ?? a.courseName).compareTo(
                  b.courseCode ?? b.courseName,
                );
              });
              return items;
            });
      });
    });
  }

  _ReplayStreamCache<StudentProfileDetails?> _profile(String studentUid) {
    return _profileCache.putIfAbsent(studentUid, () {
      return _ReplayStreamCache(() {
        return _firestore
            .collection('users')
            .doc(studentUid)
            .snapshots()
            .map((doc) {
              if (!doc.exists) return null;
              final data = doc.data();
              if (data == null) return null;
              return StudentProfileDetails.fromMap(data);
            });
      });
    });
  }

  _ReplayStreamCache<List<StudentSupportTicket>> _tickets(String studentUid) {
    return _ticketsCache.putIfAbsent(studentUid, () {
      return _ReplayStreamCache(() {
        return _firestore
            .collection('supportTickets')
            .where('requesterUid', isEqualTo: studentUid)
            .snapshots()
            .map((snap) {
              final items = snap.docs
                  .map(
                    (doc) => StudentSupportTicket.fromMap(doc.id, doc.data()),
                  )
                  .toList();
              items.sort((a, b) => b.ticketCode.compareTo(a.ticketCode));
              return items;
            });
      });
    });
  }

  @override
  Stream<List<StudentBulletin>> watchPublishedBulletins() =>
      _bulletins().stream();

  @override
  Future<StudentBulletinAttachment?> getBulletinAttachment(
    String bulletinId,
  ) async {
    final trimmed = bulletinId.trim();
    if (trimmed.isEmpty) return null;
    if (_attachmentCache.containsKey(trimmed)) {
      return _attachmentCache[trimmed];
    }
    final doc = await _firestore
        .collection('bulletinAttachments')
        .doc(trimmed)
        .get();
    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null) return null;
    final parsed = StudentBulletinAttachment.fromMap(doc.id, data);
    _attachmentCache[trimmed] = parsed;
    return parsed;
  }

  @override
  Stream<List<StudentCalendarEvent>> watchPublishedCalendarEvents() =>
      _calendar().stream();

  @override
  Stream<List<StudentAcademicResult>> watchPublishedResults(String studentUid) {
    if (studentUid.trim().isEmpty) return Stream.value(const []);
    return _results(studentUid).stream();
  }

  @override
  Stream<StudentProfileDetails?> watchStudentProfile(String studentUid) {
    if (studentUid.trim().isEmpty) return Stream.value(null);
    return _profile(studentUid).stream();
  }

  @override
  Stream<List<StudentSupportTicket>> watchSupportTickets(String studentUid) {
    if (studentUid.trim().isEmpty) return Stream.value(const []);
    return _tickets(studentUid).stream();
  }

  @override
  Future<String> submitSupportTicket({
    required String subject,
    required String description,
    required String category,
    String priority = 'normal',
  }) async {
    final callable = smartUmcCallable(_functions, 'submitSupportTicket');
    final result = await callable.call<dynamic>({
      'subject': subject.trim(),
      'description': description.trim(),
      'category': category.trim(),
      'priority': priority,
    });
    if (result.data is Map) {
      final map = Map<String, dynamic>.from(result.data as Map);
      final code = map['ticketCode'];
      if (code is String && code.trim().isNotEmpty) {
        return code.trim();
      }
    }
    return 'SUBMITTED';
  }
}

/// Safe offline/demo fallback repository that emits empty streams without
/// touching Firebase.
class EmptyStudentPortalRepository implements StudentPortalRepository {
  const EmptyStudentPortalRepository();

  @override
  Stream<List<StudentBulletin>> watchPublishedBulletins() =>
      Stream.value(const []);

  @override
  Future<StudentBulletinAttachment?> getBulletinAttachment(
    String bulletinId,
  ) async => null;

  @override
  Stream<List<StudentCalendarEvent>> watchPublishedCalendarEvents() =>
      Stream.value(const []);

  @override
  Stream<List<StudentAcademicResult>> watchPublishedResults(String studentUid) =>
      Stream.value(const []);

  @override
  Stream<StudentProfileDetails?> watchStudentProfile(String studentUid) =>
      Stream.value(null);

  @override
  Stream<List<StudentSupportTicket>> watchSupportTickets(String studentUid) =>
      Stream.value(const []);

  @override
  Future<String> submitSupportTicket({
    required String subject,
    required String description,
    required String category,
    String priority = 'normal',
  }) async => 'DEMO-LOCAL';
}
