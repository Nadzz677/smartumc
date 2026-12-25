// Data models for the Super Admin Web Portal (Stage 4A/4B).

class AdminSemesterSummary {
  const AdminSemesterSummary({
    required this.semesterId,
    required this.displayName,
    required this.academicSession,
  });

  final String semesterId;
  final String displayName;
  final String academicSession;
}

class AdminUserRecord {
  const AdminUserRecord({
    required this.uid,
    required this.role,
    required this.status,
    required this.displayName,
    required this.email,
    this.contactEmail,
    this.matricNumber,
    this.staffId,
    this.phone,
    this.icNumberMasked,
    this.programme,
    this.academicStatus,
    this.currentSemesterId,
    this.sponsor,
    this.guardian,
    this.avatarDataUrl,
    this.department,
    this.employmentStatus,
    this.dateJoined,
    this.createdAt,
  });

  final String uid;
  final String role;
  final String status;
  final String displayName;
  final String email;
  final String? contactEmail;
  final String? matricNumber;
  final String? staffId;
  final String? phone;
  final String? icNumberMasked;
  final String? programme;
  final String? academicStatus;
  final String? currentSemesterId;
  final String? sponsor;
  final Map<String, dynamic>? guardian;
  final String? avatarDataUrl;
  final String? department;
  final String? employmentStatus;
  final String? dateJoined;
  final String? createdAt;

  factory AdminUserRecord.fromMap(Map<String, dynamic> map) {
    final guardianRaw = map['guardian'];
    return AdminUserRecord(
      uid: (map['uid'] as String?) ?? '',
      role: (map['role'] as String?) ?? 'student',
      status: (map['status'] as String?) ?? 'inactive',
      displayName: (map['displayName'] as String?) ?? 'Unnamed User',
      email: (map['email'] as String?) ?? '',
      contactEmail: map['contactEmail'] as String?,
      matricNumber: map['matricNumber'] as String?,
      staffId: map['staffId'] as String?,
      phone: map['phone'] as String?,
      icNumberMasked: map['icNumberMasked'] as String?,
      programme: map['programme'] as String?,
      academicStatus: map['academicStatus'] as String?,
      currentSemesterId: map['currentSemesterId'] as String?,
      sponsor: map['sponsor'] as String?,
      guardian: guardianRaw is Map
          ? Map<String, dynamic>.from(guardianRaw)
          : null,
      avatarDataUrl: map['avatarDataUrl'] as String?,
      department: map['department'] as String?,
      employmentStatus: map['employmentStatus'] as String?,
      dateJoined: map['dateJoined'] as String?,
      createdAt: map['createdAt'] as String?,
    );
  }
}

class AdminDashboardOverview {
  const AdminDashboardOverview({
    required this.totalStudents,
    required this.activeStudents,
    required this.totalLecturers,
    required this.activeLecturers,
    required this.activeCourses,
    required this.totalOfferings,
    required this.openSupportTickets,
    required this.currentSemester,
    required this.recentStudents,
  });

  final int totalStudents;
  final int activeStudents;
  final int totalLecturers;
  final int activeLecturers;
  final int activeCourses;
  final int totalOfferings;
  final int openSupportTickets;
  final AdminSemesterSummary? currentSemester;
  final List<AdminUserRecord> recentStudents;

  factory AdminDashboardOverview.fromMap(Map<String, dynamic> map) {
    final sem = map['currentSemester'];
    final recent = map['recentStudents'];
    return AdminDashboardOverview(
      totalStudents: (map['totalStudents'] as num?)?.toInt() ?? 0,
      activeStudents: (map['activeStudents'] as num?)?.toInt() ?? 0,
      totalLecturers: (map['totalLecturers'] as num?)?.toInt() ?? 0,
      activeLecturers: (map['activeLecturers'] as num?)?.toInt() ?? 0,
      activeCourses: (map['activeCourses'] as num?)?.toInt() ?? 0,
      totalOfferings: (map['totalOfferings'] as num?)?.toInt() ?? 0,
      openSupportTickets: (map['openSupportTickets'] as num?)?.toInt() ?? 0,
      currentSemester: sem is Map
          ? AdminSemesterSummary(
              semesterId: (sem['semesterId'] as String?) ?? '',
              displayName: (sem['displayName'] as String?) ?? '',
              academicSession: (sem['academicSession'] as String?) ?? '',
            )
          : null,
      recentStudents: recent is List
          ? recent
                .whereType<Map>()
                .map((m) => AdminUserRecord.fromMap(Map<String, dynamic>.from(m)))
                .toList()
          : const [],
    );
  }
}

class AdminUserListResult {
  const AdminUserListResult({
    required this.users,
    required this.total,
    required this.active,
    required this.inactive,
  });

  final List<AdminUserRecord> users;
  final int total;
  final int active;
  final int inactive;
}

class AdminStudentProfileDetail {
  const AdminStudentProfileDetail({
    required this.student,
    required this.enrollments,
  });

  final AdminUserRecord student;
  final List<Map<String, dynamic>> enrollments;
}

class AdminPortalCatalog {
  const AdminPortalCatalog({
    required this.semesters,
    required this.courses,
    required this.offerings,
    required this.enrollments,
    required this.bulletins,
    required this.calendarEvents,
    required this.academicResults,
    required this.supportTickets,
  });

  final List<Map<String, dynamic>> semesters;
  final List<Map<String, dynamic>> courses;
  final List<Map<String, dynamic>> offerings;
  final List<Map<String, dynamic>> enrollments;
  final List<Map<String, dynamic>> bulletins;
  final List<Map<String, dynamic>> calendarEvents;
  final List<Map<String, dynamic>> academicResults;
  final List<Map<String, dynamic>> supportTickets;
}
