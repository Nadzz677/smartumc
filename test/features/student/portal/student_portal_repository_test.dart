import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/features/student/portal/student_portal_models.dart';

void main() {
  test('StudentBulletin.fromMap classifies club vs university categories', () {
    final club = StudentBulletin.fromMap('b1', {
      'title': 'Robotics Club Meetup',
      'body': 'Join us at Lab 2.',
      'category': 'club',
      'audience': 'students',
      'authorLabel': 'Robotics Club',
      'publishDate': '2026-10-15',
    });
    final academic = StudentBulletin.fromMap('b2', {
      'title': 'Midterm Timetable',
      'body': 'Check your exam rooms.',
      'category': 'academic',
      'audience': 'all',
      'authorLabel': 'Academic Office',
      'publishDate': '2026-10-16',
    });
    final general = StudentBulletin.fromMap('b3', {
      'title': 'Campus Maintenance',
      'body': 'Block B network upgrade.',
      'category': 'general',
      'audience': 'all',
      'authorLabel': 'IT Services',
      'publishDate': '2026-10-17',
    });

    expect(club.isClub, isTrue);
    expect(academic.isClub, isFalse);
    expect(general.isClub, isFalse);
  });

  test('computeStudentGpaSummary computes weighted GPA/CGPA and handles empty or null credits', () {
    final empty = computeStudentGpaSummary(const []);
    expect(empty.latestSemesterGpa, isNull);
    expect(empty.cgpa, isNull);
    expect(empty.totalCredits, 0);

    final weighted = computeStudentGpaSummary(const [
      StudentAcademicResult(
        id: 'r1',
        semesterId: 'DIT-2026-2027-S1',
        academicSession: '2026/2027',
        courseId: 'DIT2043',
        courseCode: 'DIT2043',
        courseName: 'Database Systems',
        creditHours: 3,
        grade: 'A',
        gradePoint: 4.0,
      ),
      StudentAcademicResult(
        id: 'r2',
        semesterId: 'DIT-2026-2027-S1',
        academicSession: '2026/2027',
        courseId: 'BBA1152',
        courseCode: 'BBA1152',
        courseName: 'Advanced English II',
        creditHours: 2,
        grade: 'B',
        gradePoint: 3.0,
      ),
    ]);
    // (3*4.0 + 2*3.0) / 5 = 18 / 5 = 3.60
    expect(weighted.latestSemesterGpa, closeTo(3.6, 0.001));
    expect(weighted.cgpa, closeTo(3.6, 0.001));
    expect(weighted.totalCredits, 5);

    final nullCredits = computeStudentGpaSummary(const [
      StudentAcademicResult(
        id: 'r3',
        semesterId: 'DIT-2026-2027-S1',
        academicSession: '2026/2027',
        courseId: 'sulam',
        courseCode: null,
        courseName: 'SULAM',
        creditHours: null,
        grade: 'A-',
        gradePoint: 3.7,
      ),
      StudentAcademicResult(
        id: 'r4',
        semesterId: 'DIT-2026-2027-S1',
        academicSession: '2026/2027',
        courseId: 'projek-1',
        courseCode: null,
        courseName: 'Projek 1',
        creditHours: 0,
        grade: 'B+',
        gradePoint: 3.3,
      ),
    ]);
    expect(nullCredits.latestSemesterGpa, closeTo(3.5, 0.001));
    expect(nullCredits.cgpa, closeTo(3.5, 0.001));
    expect(nullCredits.totalCredits, 0);
  });

  test('StudentCalendarEvent.fromMap parses valid dates and handles malformed dates safely', () {
    final valid = StudentCalendarEvent.fromMap('e1', {
      'title': 'Semester Registration',
      'eventType': 'registration',
      'startDate': '2026-10-20',
      'endDate': '2026-10-25',
      'academicSession': '2026/2027',
      'description': 'Register courses online.',
    });
    expect(valid.startDateTime, DateTime(2026, 10, 20));

    final invalid = StudentCalendarEvent.fromMap('e2', {
      'title': 'TBD Event',
      'eventType': 'general',
      'startDate': 'not-a-date',
    });
    expect(invalid.startDateTime, isNull);
  });

  test('StudentProfileDetails.fromMap normalizes blank strings to null', () {
    final profile = StudentProfileDetails.fromMap({
      'displayName': 'Aina Sofea',
      'matricNumber': 'dit2026001',
      'phone': '012-3456789',
      'icNumber': '   ',
      'programme': 'Diploma in Information Technology',
      'sponsor': 'PTPTN',
      'guardianName': 'Ahmad bin Ali',
      'guardianPhone': '',
    });
    expect(profile.phone, '012-3456789');
    expect(profile.icNumber, isNull);
    expect(profile.programme, 'Diploma in Information Technology');
    expect(profile.sponsor, 'PTPTN');
    expect(profile.guardianName, 'Ahmad bin Ali');
    expect(profile.guardianPhone, isNull);
  });
}
