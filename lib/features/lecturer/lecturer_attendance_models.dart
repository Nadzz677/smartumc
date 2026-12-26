// Data models for the Lecturer Web Attendance Dashboard (Stages 4B & 4C).

class LecturerSessionSummary {
  const LecturerSessionSummary({
    required this.sessionId,
    required this.courseOfferingId,
    required this.semesterId,
    required this.attendanceMode,
    required this.qrMode,
    required this.status,
    required this.classDate,
    required this.scheduleDay,
    required this.startTime,
    required this.endTime,
    required this.venue,
    required this.groupId,
    this.createdAt,
  });

  final String sessionId;
  final String courseOfferingId;
  final String semesterId;
  final String attendanceMode;
  final String qrMode;
  final String status;
  final String classDate;
  final String scheduleDay;
  final String startTime;
  final String endTime;
  final String venue;
  final String groupId;
  final String? createdAt;

  factory LecturerSessionSummary.fromMap(Map<String, dynamic> map) {
    final occ = map['occurrence'] is Map
        ? Map<String, dynamic>.from(map['occurrence'] as Map)
        : <String, dynamic>{};
    return LecturerSessionSummary(
      sessionId: (map['sessionId'] as String?) ?? '',
      courseOfferingId: (map['courseOfferingId'] as String?) ?? '',
      semesterId: (map['semesterId'] as String?) ?? '',
      attendanceMode: (map['attendanceMode'] as String?) ?? 'physical',
      qrMode: (map['qrMode'] as String?) ?? 'static',
      status: (map['status'] as String?) ?? 'created',
      classDate: (occ['classDate'] as String?) ?? '',
      scheduleDay: (occ['scheduleDay'] as String?) ?? '',
      startTime: (occ['startTime'] as String?) ?? '',
      endTime: (occ['endTime'] as String?) ?? '',
      venue: (occ['venue'] as String?) ?? '',
      groupId: (occ['groupId'] as String?) ?? '',
      createdAt: map['createdAt'] as String?,
    );
  }
}

class LecturerRosterStudent {
  const LecturerRosterStudent({
    required this.studentUid,
    required this.displayName,
    required this.matricNumber,
    required this.attendanceSubmissionStatus,
    this.scanAt,
    this.displayIndicator,
    this.locationEvidence,
    this.lecturerJudgementStatus,
  });

  final String studentUid;
  final String displayName;
  final String matricNumber;
  final String attendanceSubmissionStatus;
  final String? scanAt;
  final String? displayIndicator;
  final Map<String, dynamic>? locationEvidence;
  final String? lecturerJudgementStatus;

  bool get isAttended =>
      attendanceSubmissionStatus == 'submitted' && displayIndicator != 'red';

  factory LecturerRosterStudent.fromMap(Map<String, dynamic> map) {
    final loc = map['locationEvidence'];
    final judgement = map['lecturerJudgement'];
    final judgementStatus = judgement is Map
        ? judgement['status'] as String?
        : null;
    return LecturerRosterStudent(
      studentUid: (map['studentUid'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? 'Student',
      matricNumber: (map['matricNumber'] as String?) ?? '-',
      attendanceSubmissionStatus:
          (map['attendanceSubmissionStatus'] as String?) ?? 'pending',
      scanAt: map['scanAt'] as String?,
      displayIndicator: map['displayIndicator'] as String?,
      locationEvidence: loc is Map ? Map<String, dynamic>.from(loc) : null,
      lecturerJudgementStatus: judgementStatus,
    );
  }
}

class LecturerOfferingStudent {
  const LecturerOfferingStudent({
    required this.studentUid,
    required this.displayName,
    required this.matricNumber,
    this.contactEmail,
    this.programme,
    this.status = 'active',
  });

  final String studentUid;
  final String displayName;
  final String matricNumber;
  final String? contactEmail;
  final String? programme;
  final String status;

  factory LecturerOfferingStudent.fromMap(Map<String, dynamic> map) {
    return LecturerOfferingStudent(
      studentUid: (map['studentUid'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? 'Student',
      matricNumber: (map['matricNumber'] as String?) ?? '-',
      contactEmail: map['contactEmail'] as String?,
      programme: map['programme'] as String?,
      status: (map['status'] as String?) ?? 'active',
    );
  }
}

class LecturerSessionAttendanceDetail {
  const LecturerSessionAttendanceDetail({
    required this.sessionId,
    required this.status,
    required this.attendanceMode,
    required this.students,
  });

  final String sessionId;
  final String status;
  final String attendanceMode;
  final List<LecturerRosterStudent> students;

  int get verifiedCount =>
      students.where((s) => s.displayIndicator == 'green').length;
  int get unverifiedCount =>
      students.where((s) => s.displayIndicator == 'yellow').length;
  int get noScanCount => students
      .where(
        (s) =>
            s.displayIndicator == 'red' ||
            s.attendanceSubmissionStatus != 'submitted',
      )
      .length;
}

class LecturerQrTokenResult {
  const LecturerQrTokenResult({
    required this.sessionId,
    required this.mode,
    required this.token,
    this.validUntilMs,
  });

  final String sessionId;
  final String mode;
  final String token;
  final int? validUntilMs;
}
