import '../../../core/academics/academic_models.dart';

/// Returns the greeting label corresponding to [now]'s local hour.
String greetingForTime(DateTime now) {
  if (now.hour < 12) return 'Good morning,';
  if (now.hour < 17) return 'Good afternoon,';
  return 'Good evening,';
}

/// Formats [now] as `MON, 12 OCT · 10:00 AM` for the home schedule card header.
String formatHomeTimestamp(DateTime now) {
  const days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  const months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  final day = days[now.weekday - 1];
  final month = months[now.month - 1];
  final period = now.hour >= 12 ? 'PM' : 'AM';
  final hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
  final minute = now.minute.toString().padLeft(2, '0');
  return '$day, ${now.day} $month · $hour12:$minute $period';
}

/// Formats a validated 24-hour `HH:mm` string into `h:mm AM/PM`.
String format12HourTime(String hhMm) {
  final (hour, minute) = _parseHourMinute(hhMm);
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final minuteStr = minute.toString().padLeft(2, '0');
  return '$hour12:$minuteStr $period';
}

/// Formats a validated 24-hour `[startHhMm, endHhMm]` range into `h:mm–h:mm AM/PM`.
String format12HourRange(String startHhMm, String endHhMm) {
  final (startHour, startMinute) = _parseHourMinute(startHhMm);
  final (endHour, endMinute) = _parseHourMinute(endHhMm);
  final startPeriod = startHour >= 12 ? 'PM' : 'AM';
  final endPeriod = endHour >= 12 ? 'PM' : 'AM';
  final start12 = startHour % 12 == 0 ? 12 : startHour % 12;
  final end12 = endHour % 12 == 0 ? 12 : endHour % 12;
  final startMinStr = startMinute.toString().padLeft(2, '0');
  final endMinStr = endMinute.toString().padLeft(2, '0');
  if (startPeriod == endPeriod) {
    return '$start12:$startMinStr–$end12:$endMinStr $endPeriod';
  }
  return '$start12:$startMinStr $startPeriod–$end12:$endMinStr $endPeriod';
}

/// Formats a positive minute offset into a concise countdown like `In 30m` or `In 4h`.
String formatStartsIn(int minutesUntil) {
  if (minutesUntil <= 0) return 'Starting soon';
  if (minutesUntil < 60) return 'In ${minutesUntil}m';
  final hours = minutesUntil ~/ 60;
  final rem = minutesUntil % 60;
  if (rem == 0) return 'In ${hours}h';
  return 'In ${hours}h ${rem}m';
}

enum HomeScheduleStatus {
  inProgress,
  upcomingToday,
  allDoneToday,
  noClassesScheduled,
  unavailable,
}

class HomeScheduleItem {
  const HomeScheduleItem({
    required this.entry,
    required this.isInProgress,
    required this.isPrimary,
    required this.statusBadge,
    required this.trailingStatus,
  });

  final TimetableEntry entry;
  final bool isInProgress;
  final bool isPrimary;
  final String statusBadge;
  final String trailingStatus;
}

class HomeScheduleSummary {
  const HomeScheduleSummary({
    required this.status,
    required this.items,
  });

  final HomeScheduleStatus status;
  final List<HomeScheduleItem> items;

  factory HomeScheduleSummary.fromState(
    AcademicLoadState<List<TimetableEntry>> state,
    DateTime now,
  ) {
    if (state.status == AcademicLoadStatus.error || state.value == null) {
      return const HomeScheduleSummary(
        status: HomeScheduleStatus.unavailable,
        items: [],
      );
    }

    final recurring = state.value!
        .where((entry) => entry.scheduleType == 'recurring_weekly')
        .toList();
    if (recurring.isEmpty) {
      return const HomeScheduleSummary(
        status: HomeScheduleStatus.noClassesScheduled,
        items: [],
      );
    }

    final todayEntries = recurring
        .where((entry) => _matchesWeekday(entry.scheduleDay, now.weekday))
        .toList()
      ..sort((a, b) {
        final startCmp = _minutesOfDay(
          a.startTime,
        ).compareTo(_minutesOfDay(b.startTime));
        if (startCmp != 0) return startCmp;
        return _minutesOfDay(a.endTime).compareTo(_minutesOfDay(b.endTime));
      });

    final nowMinutes = now.hour * 60 + now.minute;
    TimetableEntry? inProgress;
    final upcoming = <TimetableEntry>[];

    for (final entry in todayEntries) {
      final start = _minutesOfDay(entry.startTime);
      final end = _minutesOfDay(entry.endTime);
      if (inProgress == null && start <= nowMinutes && nowMinutes < end) {
        inProgress = entry;
      } else if (start > nowMinutes) {
        upcoming.add(entry);
      }
    }

    if (inProgress != null) {
      final items = <HomeScheduleItem>[
        HomeScheduleItem(
          entry: inProgress,
          isInProgress: true,
          isPrimary: true,
          statusBadge: 'IN PROGRESS',
          trailingStatus: 'Ends ${format12HourTime(inProgress.endTime)}',
        ),
        if (upcoming.isNotEmpty)
          HomeScheduleItem(
            entry: upcoming.first,
            isInProgress: false,
            isPrimary: false,
            statusBadge: 'UP NEXT',
            trailingStatus: formatStartsIn(
              _minutesOfDay(upcoming.first.startTime) - nowMinutes,
            ),
          ),
      ];
      return HomeScheduleSummary(
        status: HomeScheduleStatus.inProgress,
        items: items,
      );
    }

    if (upcoming.isNotEmpty) {
      final items = <HomeScheduleItem>[
        HomeScheduleItem(
          entry: upcoming.first,
          isInProgress: false,
          isPrimary: true,
          statusBadge: 'UP NEXT',
          trailingStatus: formatStartsIn(
            _minutesOfDay(upcoming.first.startTime) - nowMinutes,
          ),
        ),
        if (upcoming.length > 1)
          HomeScheduleItem(
            entry: upcoming[1],
            isInProgress: false,
            isPrimary: false,
            statusBadge: 'UP NEXT',
            trailingStatus: formatStartsIn(
              _minutesOfDay(upcoming[1].startTime) - nowMinutes,
            ),
          ),
      ];
      return HomeScheduleSummary(
        status: HomeScheduleStatus.upcomingToday,
        items: items,
      );
    }

    return const HomeScheduleSummary(
      status: HomeScheduleStatus.allDoneToday,
      items: [],
    );
  }
}

(int, int) _parseHourMinute(String hhMm) {
  final parts = hhMm.split(':');
  return (int.parse(parts[0]), int.parse(parts[1]));
}

int _minutesOfDay(String hhMm) {
  final (hour, minute) = _parseHourMinute(hhMm);
  return hour * 60 + minute;
}

bool _matchesWeekday(String scheduleDay, int weekday) {
  const map = {
    'monday': DateTime.monday,
    'mon': DateTime.monday,
    'tuesday': DateTime.tuesday,
    'tue': DateTime.tuesday,
    'wednesday': DateTime.wednesday,
    'wed': DateTime.wednesday,
    'thursday': DateTime.thursday,
    'thu': DateTime.thursday,
    'friday': DateTime.friday,
    'fri': DateTime.friday,
    'saturday': DateTime.saturday,
    'sat': DateTime.saturday,
    'sunday': DateTime.sunday,
    'sun': DateTime.sunday,
  };
  return map[scheduleDay.trim().toLowerCase()] == weekday;
}
