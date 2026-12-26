import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/academics/academic_models.dart';
import '../../../core/academics/academic_repository.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_spacing.dart';
import '../attendance/attendance_repository.dart';
import '../attendance/qr_attendance_models.dart';
import '../portal/student_portal_models.dart';
import '../portal/student_portal_repository.dart';
import '../widgets/student_page_scaffold.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({
    required this.repository,
    this.initialTimetable,
    this.timetableFuture,
    super.key,
  });

  final AcademicRepository repository;
  final AcademicLoadState<List<TimetableEntry>>? initialTimetable;
  final Future<AcademicLoadState<List<TimetableEntry>>>? timetableFuture;

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  static const _weekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _shortDays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  int _weekOffset = 0;
  int? _selectedDayIndex;

  DateTime get _weekStart {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: today.weekday - 1 - (_weekOffset * 7)));
  }

  @override
  Widget build(BuildContext context) {
    final weekStart = _weekStart;
    final weekEnd = weekStart.add(const Duration(days: 6));

    return StudentPageScaffold(
      title: 'My Class Schedule',
      body: FutureBuilder<AcademicLoadState<List<TimetableEntry>>>(
        initialData: widget.initialTimetable,
        future: widget.timetableFuture ?? widget.repository.getStudentTimetable(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const StudentLoadingState();
          final state = snapshot.data!;
          if (state.status == AcademicLoadStatus.error || state.value == null) {
            return const StudentErrorState();
          }

          final templates = state.value!
              .where((entry) => entry.scheduleType == 'recurring_weekly')
              .toList();

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              0,
              AppSpacing.md,
              0,
              studentBottomScrollPadding(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WeekStrip(
                  weekStart: weekStart,
                  weekEnd: weekEnd,
                  shortDays: _shortDays,
                  selectedDayIndex: _selectedDayIndex,
                  onPreviousWeek: () => setState(() => _weekOffset -= 1),
                  onNextWeek: () => setState(() => _weekOffset += 1),
                  onSelectDay: (index) => setState(() {
                    _selectedDayIndex =
                        _selectedDayIndex == index ? null : index;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                if (templates.isEmpty)
                  const StudentEmptyState(
                    title: 'No classes available',
                    message: 'No classes found in your timetable yet.',
                    icon: Icons.event_busy_outlined,
                  )
                else
                  ..._buildGroupedSchedule(templates),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildGroupedSchedule(List<TimetableEntry> templates) {
    final activeDays = _selectedDayIndex == null
        ? _weekdays
        : [_weekdays[_selectedDayIndex!]];

    final widgets = <Widget>[];
    for (final day in activeDays) {
      final dayEntries = templates
          .where((entry) => entry.scheduleDay.toLowerCase() == day.toLowerCase())
          .toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));

      if (dayEntries.isEmpty && _selectedDayIndex == null) {
        continue;
      }

      if (widgets.isNotEmpty) {
        widgets.add(const SizedBox(height: AppSpacing.lg));
      }

      widgets.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                day,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.inkOf(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                '${dayEntries.length} ${dayEntries.length == 1 ? 'class' : 'classes'} · Recurring weekly',
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.mutedOf(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
      widgets.add(
        Divider(height: AppSpacing.md, color: AppColors.borderOf(context)),
      );

      if (dayEntries.isEmpty) {
        widgets.add(
          StudentCard(
            child: Text(
              'No classes scheduled',
              style: TextStyle(color: AppColors.mutedOf(context), fontSize: 14),
            ),
          ),
        );
      } else {
        for (var i = 0; i < dayEntries.length; i++) {
          if (i > 0) widgets.add(const SizedBox(height: AppSpacing.sm));
          widgets.add(_TimetableCard(entry: dayEntries[i]));
        }
      }
    }

    if (widgets.isEmpty) {
      return const [
        StudentEmptyState(
          title: 'No classes available',
          message: 'No classes found in your timetable yet.',
          icon: Icons.event_busy_outlined,
        ),
      ];
    }

    return widgets;
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.weekStart,
    required this.weekEnd,
    required this.shortDays,
    required this.selectedDayIndex,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onSelectDay,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final List<String> shortDays;
  final int? selectedDayIndex;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              key: const ValueKey('timetable-prev-week'),
              tooltip: 'Previous week',
              onPressed: onPreviousWeek,
              icon: const Icon(
                Icons.chevron_left,
                color: AppColors.brandCyan,
              ),
            ),
            Expanded(
              child: Text(
                _formatWeekRange(weekStart, weekEnd),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.inkOf(context),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('timetable-next-week'),
              tooltip: 'Next week',
              onPressed: onNextWeek,
              icon: const Icon(
                Icons.chevron_right,
                color: AppColors.brandCyan,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: List.generate(7, (index) {
            final dayDate = weekStart.add(Duration(days: index));
            final selected = selectedDayIndex == index;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < 6 ? 6 : 0),
                child: InkWell(
                  key: ValueKey('timetable-day-${shortDays[index].toLowerCase()}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelectDay(index),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.brandCyan
                          : AppColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: !selected && AppColors.isDark(context)
                          ? Border.all(color: AppColors.darkBorder)
                          : null,
                      boxShadow: AppColors.isDark(context)
                          ? null
                          : [
                              BoxShadow(
                                color: AppColors.ink.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          shortDays[index],
                          style: TextStyle(
                            color: selected
                                ? AppColors.white
                                : AppColors.mutedOf(context),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${dayDate.day}',
                          style: TextStyle(
                            color: selected
                                ? AppColors.white
                                : AppColors.inkOf(context),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _TimetableCard extends StatelessWidget {
  const _TimetableCard({required this.entry});

  final TimetableEntry entry;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final timeBg = isDark
        ? const Color(0xFF164E63)
        : const Color(0xFFE0F2FE);

    return ShadCard(
      padding: const EdgeInsets.all(16),
      radius: BorderRadius.circular(20),
      backgroundColor: AppColors.surfaceOf(context),
      border: ShadBorder.all(
        color: isDark
            ? AppColors.darkBorder
            : AppColors.borderOf(context).withValues(alpha: 0.8),
        width: 1,
      ),
      shadows: isDark
          ? const []
          : [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShadBadge.secondary(
            backgroundColor: timeBg,
            hoverBackgroundColor: timeBg,
            foregroundColor: accent,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.clock, size: 12, color: accent),
                const SizedBox(width: 5),
                Text(
                  '${entry.startTime}–${entry.endTime}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            entry.courseName,
            style: TextStyle(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${entry.courseCode ?? 'Course code unavailable'} · Group ${entry.groupId}',
            style: TextStyle(color: muted, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.user, size: 14, color: muted),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        entry.lecturerName?.trim().isNotEmpty == true
                            ? entry.lecturerName!
                            : 'Assigned Lecturer',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(LucideIcons.mapPin, size: 14, color: muted),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        entry.venue,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AcademicProgressScreen extends StatelessWidget {
  const AcademicProgressScreen({
    this.studentUid = '',
    this.repository,
    super.key,
  });

  final String studentUid;
  final StudentPortalRepository? repository;

  @override
  Widget build(BuildContext context) {
    final stream = repository != null && studentUid.isNotEmpty
        ? repository!.watchPublishedResults(studentUid)
        : null;

    return StudentPageScaffold(
      title: 'Academic Progress',
      body: stream == null
          ? _buildBody(context, const [])
          : StreamBuilder<List<StudentAcademicResult>>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const StudentLoadingState();
                }
                if (snapshot.hasError) {
                  return const StudentErrorState(
                    message: 'Unable to load academic results right now.',
                  );
                }
                return _buildBody(
                  context,
                  snapshot.data ?? const <StudentAcademicResult>[],
                );
              },
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<StudentAcademicResult> results,
  ) {
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final summary = computeStudentGpaSummary(results);
    final hasGrades = summary.cgpa != null;
    final gpaLabel = summary.latestSemesterGpa != null
        ? summary.latestSemesterGpa!.toStringAsFixed(2)
        : '-';
    final cgpaLabel = summary.cgpa != null
        ? summary.cgpa!.toStringAsFixed(2)
        : '-';
    final semesterPillLabel = summary.latestSemesterId != null
        ? '${summary.latestSemesterId} · 2026/2027'
        : 'Current semester · 2026/2027';
    final progressRatio = hasGrades ? (summary.cgpa! / 4.0).clamp(0.0, 1.0) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, AppSpacing.md, 0, 104),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DropdownPill(label: semesterPillLabel),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: StudentCard(
                  color: AppColors.paleSurfaceOf(context),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current semester GPA',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        gpaLabel,
                        style: TextStyle(
                          color: hasGrades ? accent : muted,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasGrades ? 'Published results' : 'Unavailable',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StudentCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cumulative CGPA',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cgpaLabel,
                        style: TextStyle(
                          color: hasGrades ? ink : muted,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasGrades
                            ? '${summary.totalCredits} credit hrs'
                            : 'Unavailable',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          StudentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Semester overview',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      hasGrades
                          ? '${results.length} ${results.length == 1 ? 'course' : 'courses'}'
                          : 'Unavailable',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progressRatio,
                    minHeight: 8,
                    backgroundColor: AppColors.borderOf(context),
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          StudentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasGrades ? 'Published results' : 'Results preview',
                  style: TextStyle(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (!hasGrades) ...[
                  Text(
                    'Results unavailable',
                    style: TextStyle(
                      color: ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Grades, GPA, and CGPA are not available yet.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ] else
                  for (var i = 0; i < results.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 20,
                        color: AppColors.borderOf(context),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                results[i].courseName,
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (results[i].courseCode != null)
                                    results[i].courseCode!,
                                  results[i].semesterId,
                                  if (results[i].creditHours != null)
                                    '${results[i].creditHours} cr',
                                ].join(' · '),
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.paleSurfaceOf(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                results[i].grade,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                results[i].gradePoint.toStringAsFixed(2),
                                style: TextStyle(color: muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AcademicCalendarScreen extends StatefulWidget {
  const AcademicCalendarScreen({this.repository, super.key});

  final StudentPortalRepository? repository;

  @override
  State<AcademicCalendarScreen> createState() => _AcademicCalendarScreenState();
}

class _AcademicCalendarScreenState extends State<AcademicCalendarScreen> {
  static const _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
    });
  }

  bool _hasEventOnDay(List<StudentCalendarEvent> events, DateTime day) {
    for (final ev in events) {
      final start = ev.startDateTime;
      if (start == null) continue;
      final end = ev.endDateTime ?? start;
      if (!day.isBefore(start) && !day.isAfter(end)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final stream = widget.repository?.watchPublishedCalendarEvents();
    return StudentPageScaffold(
      title: 'Academic Calendar',
      body: stream == null
          ? _buildBody(context, const [])
          : StreamBuilder<List<StudentCalendarEvent>>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const StudentLoadingState();
                }
                if (snapshot.hasError) {
                  return const StudentErrorState(
                    message: 'Unable to load academic calendar right now.',
                  );
                }
                return _buildBody(
                  context,
                  snapshot.data ?? const <StudentCalendarEvent>[],
                );
              },
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<StudentCalendarEvent> events,
  ) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    final firstWeekdayOffset =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday - 1;
    final totalCells = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, AppSpacing.md, 0, 104),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudentCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      key: const ValueKey('calendar-prev-month'),
                      tooltip: 'Previous month',
                      onPressed: () => _shiftMonth(-1),
                      icon: const Icon(
                        Icons.chevron_left,
                        color: AppColors.brandCyan,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.inkOf(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('calendar-next-month'),
                      tooltip: 'Next month',
                      onPressed: () => _shiftMonth(1),
                      icon: const Icon(
                        Icons.chevron_right,
                        color: AppColors.brandCyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: _weekdays
                      .map(
                        (day) => Expanded(
                          child: Center(
                            child: Text(
                              day,
                              style: const TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.xs),
                for (var weekStart = 0; weekStart < totalCells; weekStart += 7)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: List.generate(7, (col) {
                        final dayNumber =
                            weekStart + col - firstWeekdayOffset + 1;
                        if (dayNumber < 1 || dayNumber > daysInMonth) {
                          return const Expanded(child: SizedBox(height: 36));
                        }
                        final cellDate = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month,
                          dayNumber,
                        );
                        final isToday =
                            now.year == cellDate.year &&
                            now.month == cellDate.month &&
                            now.day == cellDate.day;
                        final hasEvent = _hasEventOnDay(events, cellDate);
                        return Expanded(
                          child: Container(
                            height: 38,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: isToday
                                  ? AppColors.paleSurfaceOf(context)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$dayNumber',
                                  style: TextStyle(
                                    color: isToday
                                        ? AppColors.accentOf(context)
                                        : AppColors.inkOf(context),
                                    fontSize: 13,
                                    fontWeight: isToday || hasEvent
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                if (hasEvent)
                                  Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    width: 5,
                                    height: 5,
                                    decoration: const BoxDecoration(
                                      color: AppColors.brandCyan,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.brandCyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Academic date / deadline',
                      style: TextStyle(color: AppColors.slate, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          StudentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming academic dates',
                  style: TextStyle(
                    color: AppColors.inkOf(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (events.isEmpty) ...[
                  Text(
                    'No academic dates available',
                    style: TextStyle(
                      color: AppColors.inkOf(context),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Official semester dates and academic events will appear here once published.',
                    style: TextStyle(
                      color: AppColors.mutedOf(context),
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ] else
                  for (var i = 0; i < events.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 20,
                        color: AppColors.borderOf(context),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 5),
                          decoration: const BoxDecoration(
                            color: AppColors.brandCyan,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      events[i].title,
                                      style: TextStyle(
                                        color: AppColors.inkOf(context),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.paleSurfaceOf(context),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      events[i].eventType.toUpperCase(),
                                      style: TextStyle(
                                        color: AppColors.accentOf(context),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                events[i].endDate != null &&
                                        events[i].endDate != events[i].startDate
                                    ? '${events[i].startDate} to ${events[i].endDate}'
                                    : events[i].startDate,
                                style: TextStyle(
                                  color: AppColors.mutedOf(context),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (events[i].description != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  events[i].description!,
                                  style: TextStyle(
                                    color: AppColors.mutedOf(context),
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({
    this.repository,
    this.initialHistory,
    this.historyFuture,
    super.key,
  });

  final AttendanceRepository? repository;
  final StudentAttendanceHistoryResult? initialHistory;
  final Future<StudentAttendanceHistoryResult>? historyFuture;

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  Future<StudentAttendanceHistoryResult>? _future;
  String _selectedCourseFilter = 'all';
  String _selectedStatusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _future =
        widget.historyFuture ?? widget.repository?.getStudentAttendanceHistory();
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) {
      return _buildBody(
        context,
        data: widget.initialHistory,
        loading: false,
        error: null,
      );
    }

    return FutureBuilder<StudentAttendanceHistoryResult>(
      initialData: widget.initialHistory,
      future: future,
      builder: (context, snapshot) {
        return _buildBody(
          context,
          data: snapshot.data,
          loading:
              snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData,
          error: snapshot.hasError
              ? 'Unable to load attendance history right now.'
              : null,
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required StudentAttendanceHistoryResult? data,
    required bool loading,
    required String? error,
  }) {
    final isDark = AppColors.isDark(context);
    final verifiedText = data != null ? '${data.summary.verifiedCount}' : '-';
    final unverifiedText =
        data != null ? '${data.summary.unverifiedCount}' : '-';
    final missingText = data != null ? '${data.summary.missingCount}' : '-';

    final allRecords = data?.records ?? const <StudentAttendanceHistoryRecord>[];
    final distinctCourses = <String, String>{};
    for (final rec in allRecords) {
      final key = rec.courseCode?.isNotEmpty == true
          ? rec.courseCode!
          : rec.courseName;
      final label = rec.courseCode != null
          ? '${rec.courseCode} · ${rec.courseName}'
          : rec.courseName;
      distinctCourses[key] = label;
    }
    final activeCourseKey = distinctCourses.containsKey(_selectedCourseFilter)
        ? _selectedCourseFilter
        : 'all';

    final filteredRecords = allRecords.where((rec) {
      if (activeCourseKey != 'all') {
        final key = rec.courseCode?.isNotEmpty == true
            ? rec.courseCode!
            : rec.courseName;
        if (key != activeCourseKey) return false;
      }
      if (_selectedStatusFilter == 'green' && rec.displayIndicator != 'green') {
        return false;
      }
      if (_selectedStatusFilter == 'yellow' &&
          rec.displayIndicator != 'yellow') {
        return false;
      }
      if (_selectedStatusFilter == 'red' && rec.displayIndicator != 'red') {
        return false;
      }
      return true;
    }).toList();

    return StudentPageScaffold(
      title: 'Attendance History',
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, AppSpacing.md, 0, 104),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _IndicatorSummaryCard(
                    label: 'Verified attendance',
                    count: verifiedText,
                    background: isDark
                        ? const Color(0xFF123328)
                        : const Color(0xFFF0FDF4),
                    border: isDark
                        ? const Color(0xFF1E523F)
                        : const Color(0xFFBBF7D0),
                    foreground: isDark
                        ? const Color(0xFF34D399)
                        : const Color(0xFF166534),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _IndicatorSummaryCard(
                    label: 'Unverified attendance',
                    count: unverifiedText,
                    background: isDark
                        ? const Color(0xFF362813)
                        : const Color(0xFFFEFCE8),
                    border: isDark
                        ? const Color(0xFF63481E)
                        : const Color(0xFFFDE68A),
                    foreground: isDark
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFF854D0E),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _IndicatorSummaryCard(
                    label: 'No recorded scan',
                    count: missingText,
                    background: isDark
                        ? const Color(0xFF3A1A1E)
                        : const Color(0xFFFEF2F2),
                    border: isDark
                        ? const Color(0xFF692B32)
                        : const Color(0xFFFECACA),
                    foreground: isDark
                        ? const Color(0xFFF87171)
                        : const Color(0xFF991B1B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _FilterDropdownPill<String>(
                    key: const ValueKey('attendance-subject-filter'),
                    value: activeCourseKey,
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text(
                          'All subjects',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final entry in distinctCourses.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedCourseFilter = v ?? 'all'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _FilterDropdownPill<String>(
                    key: const ValueKey('attendance-status-filter'),
                    value: _selectedStatusFilter,
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('All statuses'),
                      ),
                      DropdownMenuItem(value: 'green', child: Text('Verified')),
                      DropdownMenuItem(
                        value: 'yellow',
                        child: Text('Unverified'),
                      ),
                      DropdownMenuItem(value: 'red', child: Text('No Scan')),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedStatusFilter = v ?? 'all'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            StudentCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attendance records',
                    style: TextStyle(
                      color: AppColors.inkOf(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (error != null)
                    Text(
                      error,
                      style: TextStyle(
                        color: AppColors.mutedOf(context),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    )
                  else if (data == null) ...[
                    Text(
                      'Attendance history unavailable',
                      style: TextStyle(
                        color: AppColors.inkOf(context),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your past attendance records are not available here yet.',
                      style: TextStyle(
                        color: AppColors.mutedOf(context),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ] else if (allRecords.isEmpty) ...[
                    Text(
                      'No attendance records yet',
                      style: TextStyle(
                        color: AppColors.inkOf(context),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your QR attendance scans will appear here once recorded.',
                      style: TextStyle(
                        color: AppColors.mutedOf(context),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ] else if (filteredRecords.isEmpty) ...[
                    Text(
                      'No matching attendance records',
                      style: TextStyle(
                        color: AppColors.inkOf(context),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Try changing the subject or status filter above.',
                      style: TextStyle(
                        color: AppColors.mutedOf(context),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ] else
                    for (var i = 0; i < filteredRecords.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 20,
                          color: AppColors.dividerOf(context),
                        ),
                      _AttendanceHistoryRow(record: filteredRecords[i]),
                    ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'A missing scan does not automatically mark you absent. Final attendance follows university rules.',
              style: TextStyle(
                color: AppColors.mutedOf(context),
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceHistoryRow extends StatelessWidget {
  const _AttendanceHistoryRow({required this.record});

  final StudentAttendanceHistoryRecord record;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final (badgeBg, badgeFg, badgeLabel) = switch (record.displayIndicator) {
      'green' => (
        isDark ? const Color(0xFF123328) : const Color(0xFFECFDF5),
        isDark ? const Color(0xFF34D399) : const Color(0xFF15803D),
        'Verified',
      ),
      'yellow' => (
        isDark ? const Color(0xFF362813) : const Color(0xFFFFFBEB),
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        'Unverified',
      ),
      'red' => (
        isDark ? const Color(0xFF3A1A1E) : const Color(0xFFFEF2F2),
        isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
        'No Scan',
      ),
      _ => (
        AppColors.paleSurfaceOf(context),
        AppColors.mutedOf(context),
        record.submissionStatus,
      ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.courseCode != null
                    ? '${record.courseCode} · ${record.courseName}'
                    : record.courseName,
                style: TextStyle(
                  color: AppColors.inkOf(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${record.classDate} · ${record.startTime}-${record.endTime} · ${record.venue}',
                style: TextStyle(
                  color: AppColors.mutedOf(context),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            badgeLabel,
            style: TextStyle(
              color: badgeFg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _IndicatorSummaryCard extends StatelessWidget {
  const _IndicatorSummaryCard({
    required this.label,
    required this.count,
    required this.background,
    required this.border,
    required this.foreground,
  });

  final String label;
  final String count;
  final Color background;
  final Color border;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            count,
            style: TextStyle(
              color: foreground,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterDropdownPill<T> extends StatelessWidget {
  const _FilterDropdownPill({
    required this.value,
    required this.items,
    required this.onChanged,
    super.key,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          icon: Icon(
            Icons.keyboard_arrow_down,
            size: 18,
            color: AppColors.accentOf(context),
          ),
          style: TextStyle(
            color: AppColors.inkOf(context),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _DropdownPill extends StatelessWidget {
  const _DropdownPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.inkOf(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(
            Icons.keyboard_arrow_down,
            size: 18,
            color: AppColors.accentOf(context),
          ),
        ],
      ),
    );
  }
}

const _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _shortMonthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatWeekRange(DateTime start, DateTime end) {
  if (start.month == end.month && start.year == end.year) {
    return '${start.day}–${end.day} ${_monthNames[end.month - 1]} ${end.year}';
  }
  return '${start.day} ${_shortMonthNames[start.month - 1]}–${end.day} ${_shortMonthNames[end.month - 1]} ${end.year}';
}
