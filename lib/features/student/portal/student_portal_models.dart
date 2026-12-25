// Domain models for live Student mobile portal data synced from Firestore
// and Cloud Functions (Bulletins, Calendar Events, Academic Results, Profile,
// and Support Tickets).

String? _cleanString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

class StudentBulletin {
  const StudentBulletin({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.audience,
    required this.authorLabel,
    this.publishDate,
    this.eventDate,
    this.eventTime,
    this.eventVenue,
    this.eventDeadline,
    this.attachmentName,
    this.attachmentType,
    this.attachmentMimeType,
    this.attachmentUrl,
    this.hasInlineAttachment = false,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final String audience;
  final String authorLabel;
  final String? publishDate;
  final String? eventDate;
  final String? eventTime;
  final String? eventVenue;
  final String? eventDeadline;
  final String? attachmentName;
  final String? attachmentType;
  final String? attachmentMimeType;
  final String? attachmentUrl;
  final bool hasInlineAttachment;

  /// Categories other than 'club' ('university', 'academic', 'general',
  /// 'examination') appear under University Bulletin.
  bool get isClub => category.toLowerCase() == 'club';

  bool get hasEventDetails =>
      eventDate != null ||
      eventTime != null ||
      eventVenue != null ||
      eventDeadline != null;

  bool get hasAttachment =>
      attachmentName != null && (hasInlineAttachment || attachmentUrl != null);

  bool get isPdfAttachment =>
      attachmentType == 'pdf' ||
      (attachmentMimeType?.toLowerCase() == 'application/pdf') ||
      (attachmentName?.toLowerCase().endsWith('.pdf') ?? false);

  factory StudentBulletin.fromMap(String id, Map<String, dynamic> data) {
    return StudentBulletin(
      id: id,
      title: _cleanString(data['title']) ?? 'Announcement',
      body: _cleanString(data['body']) ?? '',
      category: _cleanString(data['category']) ?? 'university',
      audience: _cleanString(data['audience']) ?? 'all',
      authorLabel:
          _cleanString(data['authorLabel']) ?? 'University Administration',
      publishDate: _cleanString(data['publishDate']),
      eventDate: _cleanString(data['eventDate']),
      eventTime: _cleanString(data['eventTime']),
      eventVenue: _cleanString(data['eventVenue']),
      eventDeadline: _cleanString(data['eventDeadline']),
      attachmentName: _cleanString(data['attachmentName']),
      attachmentType: _cleanString(data['attachmentType']),
      attachmentMimeType: _cleanString(data['attachmentMimeType']),
      attachmentUrl: _cleanString(data['attachmentUrl']),
      hasInlineAttachment: data['hasInlineAttachment'] == true,
    );
  }
}

class StudentBulletinAttachment {
  const StudentBulletinAttachment({
    required this.bulletinId,
    required this.fileName,
    required this.mimeType,
    required this.dataBase64,
  });

  final String bulletinId;
  final String fileName;
  final String mimeType;
  final String dataBase64;

  bool get isPdf => mimeType.toLowerCase() == 'application/pdf';

  factory StudentBulletinAttachment.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return StudentBulletinAttachment(
      bulletinId: _cleanString(data['bulletinId']) ?? id,
      fileName: _cleanString(data['fileName']) ?? 'Document',
      mimeType: _cleanString(data['mimeType']) ?? 'application/pdf',
      dataBase64: _cleanString(data['dataBase64']) ?? '',
    );
  }
}

class StudentCalendarEvent {
  const StudentCalendarEvent({
    required this.id,
    required this.title,
    required this.eventType,
    required this.startDate,
    this.endDate,
    this.academicSession,
    this.description,
  });

  final String id;
  final String title;
  final String eventType;
  final String startDate;
  final String? endDate;
  final String? academicSession;
  final String? description;

  DateTime? get startDateTime => _parseIsoDate(startDate);
  DateTime? get endDateTime => endDate != null ? _parseIsoDate(endDate!) : null;

  static DateTime? _parseIsoDate(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 10) return null;
    final parts = trimmed.substring(0, 10).split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }

  factory StudentCalendarEvent.fromMap(String id, Map<String, dynamic> data) {
    return StudentCalendarEvent(
      id: id,
      title: _cleanString(data['title']) ?? 'Academic Event',
      eventType: _cleanString(data['eventType']) ?? 'general',
      startDate: _cleanString(data['startDate']) ?? '',
      endDate: _cleanString(data['endDate']),
      academicSession: _cleanString(data['academicSession']),
      description: _cleanString(data['description']),
    );
  }
}

class StudentAcademicResult {
  const StudentAcademicResult({
    required this.id,
    required this.semesterId,
    required this.academicSession,
    required this.courseId,
    required this.courseName,
    required this.grade,
    required this.gradePoint,
    this.courseCode,
    this.creditHours,
  });

  final String id;
  final String semesterId;
  final String academicSession;
  final String courseId;
  final String? courseCode;
  final String courseName;
  final int? creditHours;
  final String grade;
  final double gradePoint;

  factory StudentAcademicResult.fromMap(String id, Map<String, dynamic> data) {
    final rawCredits = data['creditHours'];
    final parsedCredits = rawCredits is num ? rawCredits.toInt() : null;
    final rawGp = data['gradePoint'];
    final parsedGp = rawGp is num ? rawGp.toDouble() : 0.0;
    return StudentAcademicResult(
      id: id,
      semesterId: _cleanString(data['semesterId']) ?? '',
      academicSession: _cleanString(data['academicSession']) ?? '2026/2027',
      courseId: _cleanString(data['courseId']) ?? '',
      courseCode: _cleanString(data['courseCode']),
      courseName: _cleanString(data['courseName']) ?? (_cleanString(data['courseId']) ?? 'Course'),
      creditHours: parsedCredits,
      grade: _cleanString(data['grade']) ?? '-',
      gradePoint: parsedGp,
    );
  }
}

class StudentGpaSummary {
  const StudentGpaSummary({
    required this.latestSemesterGpa,
    required this.cgpa,
    required this.latestSemesterId,
    required this.totalCredits,
  });

  final double? latestSemesterGpa;
  final double? cgpa;
  final String? latestSemesterId;
  final int totalCredits;
}

double? _weightedOrSimpleAverage(List<StudentAcademicResult> items) {
  if (items.isEmpty) return null;
  var weightedSum = 0.0;
  var creditSum = 0;
  for (final item in items) {
    final credits = item.creditHours;
    if (credits != null && credits > 0) {
      weightedSum += item.gradePoint * credits;
      creditSum += credits;
    }
  }
  if (creditSum > 0) {
    return weightedSum / creditSum;
  }
  final simpleSum = items.fold<double>(0.0, (sum, item) => sum + item.gradePoint);
  return simpleSum / items.length;
}

StudentGpaSummary computeStudentGpaSummary(List<StudentAcademicResult> results) {
  if (results.isEmpty) {
    return const StudentGpaSummary(
      latestSemesterGpa: null,
      cgpa: null,
      latestSemesterId: null,
      totalCredits: 0,
    );
  }

  final semesterIds = results.map((r) => r.semesterId).toSet().toList()..sort();
  final latestSemester = semesterIds.last;
  final latestResults = results.where((r) => r.semesterId == latestSemester).toList();
  final totalCredits = results.fold<int>(
    0,
    (sum, r) => sum + ((r.creditHours != null && r.creditHours! > 0) ? r.creditHours! : 0),
  );

  return StudentGpaSummary(
    latestSemesterGpa: _weightedOrSimpleAverage(latestResults),
    cgpa: _weightedOrSimpleAverage(results),
    latestSemesterId: latestSemester.isEmpty ? null : latestSemester,
    totalCredits: totalCredits,
  );
}

class StudentProfileDetails {
  const StudentProfileDetails({
    this.displayName,
    this.matricNumber,
    this.email,
    this.contactEmail,
    this.phone,
    this.icNumber,
    this.programme,
    this.sponsor,
    this.guardianName,
    this.guardianPhone,
    this.avatarDataUrl,
  });

  final String? displayName;
  final String? matricNumber;
  final String? email;
  final String? contactEmail;
  final String? phone;
  final String? icNumber;
  final String? programme;
  final String? sponsor;
  final String? guardianName;
  final String? guardianPhone;
  final String? avatarDataUrl;

  factory StudentProfileDetails.fromMap(Map<String, dynamic> data) {
    final guardianRaw = data['guardian'];
    final guardianMap = guardianRaw is Map
        ? Map<String, dynamic>.from(guardianRaw)
        : null;
    return StudentProfileDetails(
      displayName: _cleanString(data['displayName']),
      matricNumber: _cleanString(data['matricNumber']),
      email: _cleanString(data['email']),
      contactEmail: _cleanString(data['contactEmail']),
      phone: _cleanString(data['phone']),
      icNumber:
          _cleanString(data['icNumber']) ??
          _cleanString(data['icNumberMasked']),
      programme: _cleanString(data['programme']),
      sponsor: _cleanString(data['sponsor']),
      guardianName:
          _cleanString(data['guardianName']) ??
          _cleanString(guardianMap?['name']),
      guardianPhone:
          _cleanString(data['guardianPhone']) ??
          _cleanString(guardianMap?['phone']),
      avatarDataUrl: _cleanString(data['avatarDataUrl']),
    );
  }
}

class StudentSupportTicket {
  const StudentSupportTicket({
    required this.id,
    required this.ticketCode,
    required this.subject,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    this.resolutionNote,
  });

  final String id;
  final String ticketCode;
  final String subject;
  final String description;
  final String category;
  final String priority;
  final String status;
  final String? resolutionNote;

  factory StudentSupportTicket.fromMap(String id, Map<String, dynamic> data) {
    return StudentSupportTicket(
      id: id,
      ticketCode: _cleanString(data['ticketCode']) ?? id,
      subject: _cleanString(data['subject']) ?? 'Support Request',
      description: _cleanString(data['description']) ?? '',
      category: _cleanString(data['category']) ?? 'Other',
      priority: _cleanString(data['priority']) ?? 'normal',
      status: _cleanString(data['status']) ?? 'open',
      resolutionNote: _cleanString(data['resolutionNote']),
    );
  }
}
