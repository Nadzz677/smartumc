import 'package:flutter/foundation.dart';

enum StudentThemePreference { light, dark, system }

enum SampleLocationPermissionState { granted, notGranted, denied }

class TechnicalIssueDraft {
  const TechnicalIssueDraft({
    required this.category,
    required this.description,
    required this.submittedAt,
  });

  final String category;
  final String description;
  final DateTime submittedAt;
}

/// Session-scoped settings state shared across student Settings sub-pages.
class StudentSettingsController extends ChangeNotifier {
  bool _academicAnnouncements = true;
  bool _classScheduleChanges = true;
  bool _attendanceReminders = false;
  bool _academicDeadlines = true;
  StudentThemePreference _themePreference = StudentThemePreference.light;
  SampleLocationPermissionState _sampleLocationState =
      SampleLocationPermissionState.granted;
  final List<TechnicalIssueDraft> _submittedIssues = [];

  bool get academicAnnouncements => _academicAnnouncements;
  bool get classScheduleChanges => _classScheduleChanges;
  bool get attendanceReminders => _attendanceReminders;
  bool get academicDeadlines => _academicDeadlines;
  StudentThemePreference get themePreference => _themePreference;
  SampleLocationPermissionState get sampleLocationState =>
      _sampleLocationState;
  List<TechnicalIssueDraft> get submittedIssues =>
      List.unmodifiable(_submittedIssues);

  void setAcademicAnnouncements(bool value) {
    if (_academicAnnouncements == value) return;
    _academicAnnouncements = value;
    notifyListeners();
  }

  void setClassScheduleChanges(bool value) {
    if (_classScheduleChanges == value) return;
    _classScheduleChanges = value;
    notifyListeners();
  }

  void setAttendanceReminders(bool value) {
    if (_attendanceReminders == value) return;
    _attendanceReminders = value;
    notifyListeners();
  }

  void setAcademicDeadlines(bool value) {
    if (_academicDeadlines == value) return;
    _academicDeadlines = value;
    notifyListeners();
  }

  void resetNotificationDefaults() {
    _academicAnnouncements = true;
    _classScheduleChanges = true;
    _attendanceReminders = false;
    _academicDeadlines = true;
    notifyListeners();
  }

  void setThemePreference(StudentThemePreference value) {
    if (_themePreference == value) return;
    _themePreference = value;
    notifyListeners();
  }

  void setSampleLocationState(SampleLocationPermissionState value) {
    if (_sampleLocationState == value) return;
    _sampleLocationState = value;
    notifyListeners();
  }

  void recordIssueReport({
    required String category,
    required String description,
    DateTime? now,
  }) {
    _submittedIssues.add(
      TechnicalIssueDraft(
        category: category,
        description: description.trim(),
        submittedAt: now ?? DateTime.now(),
      ),
    );
    notifyListeners();
  }
}
