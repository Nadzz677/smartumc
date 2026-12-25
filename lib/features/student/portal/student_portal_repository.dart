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

  @override
  Stream<List<StudentBulletin>> watchPublishedBulletins() {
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
  }

  @override
  Future<StudentBulletinAttachment?> getBulletinAttachment(
    String bulletinId,
  ) async {
    if (bulletinId.trim().isEmpty) return null;
    final doc = await _firestore
        .collection('bulletinAttachments')
        .doc(bulletinId)
        .get();
    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null) return null;
    return StudentBulletinAttachment.fromMap(doc.id, data);
  }

  @override
  Stream<List<StudentCalendarEvent>> watchPublishedCalendarEvents() {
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
  }

  @override
  Stream<List<StudentAcademicResult>> watchPublishedResults(String studentUid) {
    if (studentUid.trim().isEmpty) return Stream.value(const []);
    return _firestore
        .collection('academicResults')
        .where('studentUid', isEqualTo: studentUid)
        .where('status', isEqualTo: 'published')
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((doc) => StudentAcademicResult.fromMap(doc.id, doc.data()))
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
  }

  @override
  Stream<StudentProfileDetails?> watchStudentProfile(String studentUid) {
    if (studentUid.trim().isEmpty) return Stream.value(null);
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
  }

  @override
  Stream<List<StudentSupportTicket>> watchSupportTickets(String studentUid) {
    if (studentUid.trim().isEmpty) return Stream.value(const []);
    return _firestore
        .collection('supportTickets')
        .where('requesterUid', isEqualTo: studentUid)
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((doc) => StudentSupportTicket.fromMap(doc.id, doc.data()))
              .toList();
          items.sort((a, b) => b.ticketCode.compareTo(a.ticketCode));
          return items;
        });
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
