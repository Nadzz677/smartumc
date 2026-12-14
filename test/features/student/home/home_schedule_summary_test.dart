import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/academics/academic_models.dart';
import 'package:smartumc/features/student/home/home_schedule_summary.dart';

TimetableEntry _entry({
  required String day,
  required String start,
  required String end,
  String courseName = 'Database Systems',
  String? courseCode = 'DIT 2033',
  String groupId = 'DIT 2A',
  String venue = 'Lab B2',
  String scheduleType = 'recurring_weekly',
  DateTime? classDate,
}) {
  return TimetableEntry(
    scheduleType: scheduleType,
    scheduleDay: day,
    startTime: start,
    endTime: end,
    courseName: courseName,
    courseCode: courseCode,
    groupId: groupId,
    venue: venue,
    lecturerUid: 'synthetic-lecturer',
    classDate: classDate,
  );
}

void main() {
  test('greetingForTime returns morning, afternoon, and evening labels', () {
    expect(greetingForTime(DateTime(2026, 10, 12, 8, 30)), 'Good morning,');
    expect(greetingForTime(DateTime(2026, 10, 12, 12, 0)), 'Good afternoon,');
    expect(greetingForTime(DateTime(2026, 10, 12, 16, 59)), 'Good afternoon,');
    expect(greetingForTime(DateTime(2026, 10, 12, 17, 0)), 'Good evening,');
  });

  test('formatHomeTimestamp formats day, date, month, and 12-hour time', () {
    expect(
      formatHomeTimestamp(DateTime(2026, 10, 12, 10, 0)),
      'MON, 12 OCT · 10:00 AM',
    );
    expect(
      formatHomeTimestamp(DateTime(2026, 11, 27, 14, 5)),
      'FRI, 27 NOV · 2:05 PM',
    );
  });

  test('format12HourRange collapses shared AM/PM and keeps mixed periods', () {
    expect(format12HourRange('09:00', '11:00'), '9:00–11:00 AM');
    expect(format12HourRange('14:00', '16:00'), '2:00–4:00 PM');
    expect(format12HourRange('11:00', '13:00'), '11:00 AM–1:00 PM');
  });

  test('fromState handles error and empty states', () {
    final now = DateTime(2026, 10, 12, 10, 0);
    final errorSummary = HomeScheduleSummary.fromState(
      AcademicLoadState.error(Exception('synthetic error')),
      now,
    );
    expect(errorSummary.status, HomeScheduleStatus.unavailable);
    expect(errorSummary.items, isEmpty);

    final emptySummary = HomeScheduleSummary.fromState(
      const AcademicLoadState.empty([]),
      now,
    );
    expect(emptySummary.status, HomeScheduleStatus.noClassesScheduled);
    expect(emptySummary.items, isEmpty);
  });

  test('fromState selects IN PROGRESS and UP NEXT for today ignoring dated entries', () {
    final now = DateTime(2026, 10, 12, 10, 0); // Monday 10:00 AM
    final state = AcademicLoadState.data([
      _entry(day: 'Monday', start: '09:00', end: '11:00'),
      _entry(
        day: 'Monday',
        start: '14:00',
        end: '16:00',
        courseName: 'Web Development',
        courseCode: 'DIT 2053',
        venue: 'Room A-04',
      ),
      _entry(
        day: 'Monday',
        start: '10:30',
        end: '11:30',
        scheduleType: 'dated_occurrence',
        classDate: DateTime(2026, 10, 12),
        courseName: 'Dated Occurrence Ignored',
      ),
    ]);

    final summary = HomeScheduleSummary.fromState(state, now);
    expect(summary.status, HomeScheduleStatus.inProgress);
    expect(summary.items, hasLength(2));
    expect(summary.items[0].isPrimary, isTrue);
    expect(summary.items[0].statusBadge, 'IN PROGRESS');
    expect(summary.items[0].trailingStatus, 'Ends 11:00 AM');
    expect(summary.items[1].isPrimary, isFalse);
    expect(summary.items[1].statusBadge, 'UP NEXT');
    expect(summary.items[1].trailingStatus, 'In 4h');
  });

  test('fromState highlights UP NEXT as primary when no class is in progress', () {
    final now = DateTime(2026, 10, 12, 8, 30); // Monday 8:30 AM
    final state = AcademicLoadState.data([
      _entry(day: 'Monday', start: '09:00', end: '11:00'),
    ]);

    final summary = HomeScheduleSummary.fromState(state, now);
    expect(summary.status, HomeScheduleStatus.upcomingToday);
    expect(summary.items, hasLength(1));
    expect(summary.items[0].isPrimary, isTrue);
    expect(summary.items[0].statusBadge, 'UP NEXT');
    expect(summary.items[0].trailingStatus, 'In 30m');
  });

  test('fromState returns allDoneToday when recurring classes exist on other days or earlier', () {
    final now = DateTime(2026, 10, 12, 18, 0); // Monday 6:00 PM
    final state = AcademicLoadState.data([
      _entry(day: 'Monday', start: '09:00', end: '11:00'),
      _entry(day: 'Tuesday', start: '09:00', end: '11:00'),
    ]);

    final summary = HomeScheduleSummary.fromState(state, now);
    expect(summary.status, HomeScheduleStatus.allDoneToday);
    expect(summary.items, isEmpty);
  });
}
