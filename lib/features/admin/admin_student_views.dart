import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/media/web_file_picker.dart';
import 'admin_form_modal.dart';
import 'admin_models.dart';
import 'admin_repository.dart';

const kAdminPrimaryBlue = Color(0xFF1A6EBF);

ButtonStyle adminPrimaryButtonStyle() => FilledButton.styleFrom(
      backgroundColor: kAdminPrimaryBlue,
      foregroundColor: AppColors.white,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );

Widget adminSurfaceCard({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(20),
}) {
  return Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: child,
  );
}

/// Full-width styled DataTable with a subtle #F8FAFC header strip.
Widget adminFullWidthTable({
  required List<DataColumn> columns,
  required List<DataRow> rows,
}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: const WidgetStatePropertyAll(Color(0xFFF8FAFC)),
              headingRowHeight: 46,
              dataRowMinHeight: 54,
              dataRowMaxHeight: 62,
              horizontalMargin: 20,
              columnSpacing: 26,
              dividerThickness: 1,
              headingTextStyle: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
              columns: columns,
              rows: rows,
            ),
          ),
        ),
      );
    },
  );
}

Widget adminStatCard({
  required String label,
  required String value,
  required String subtitle,
  required IconData icon,
}) {
  return adminSurfaceCard(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.slate,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(icon, size: 18, color: kAdminPrimaryBlue),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.slate, fontSize: 12),
        ),
      ],
    ),
  );
}

Widget adminStatusBadge(String status) {
  final normalized = status.toLowerCase();
  final (bg, fg, label) = switch (normalized) {
    'active' || 'published' || 'enrolled' || 'confirmed' || 'resolved' => (
      const Color(0xFFECFDF5),
      const Color(0xFF15803D),
      status[0].toUpperCase() + status.substring(1),
    ),
    'pending' || 'scheduled' || 'in_progress' || 'on_leave' || 'tentative' => (
      const Color(0xFFFFFBEB),
      const Color(0xFFB45309),
      status.replaceAll('_', ' '),
    ),
    'inactive' || 'rejected' || 'dropped' || 'archived' || 'conflict' => (
      const Color(0xFFFEF2F2),
      const Color(0xFFB91C1C),
      status[0].toUpperCase() + status.substring(1),
    ),
    _ => (
      const Color(0xFFF1F5F9),
      const Color(0xFF475569),
      status,
    ),
  };

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

/// Add New Student form matching PDF Page 13 with synthetic password provisioning.
class AdminAddStudentView extends StatefulWidget {
  const AdminAddStudentView({
    required this.repository,
    required this.semesters,
    required this.onCancel,
    required this.onSaved,
    super.key,
  });

  final AdminRepository repository;
  final List<Map<String, dynamic>> semesters;
  final VoidCallback onCancel;
  final ValueChanged<Map<String, dynamic>> onSaved;

  @override
  State<AdminAddStudentView> createState() => _AdminAddStudentViewState();
}

class _AdminAddStudentViewState extends State<AdminAddStudentView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _icCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _sponsorCtrl = TextEditingController();
  final _guardianNameCtrl = TextEditingController();
  final _guardianRelCtrl = TextEditingController();
  final _guardianPhoneCtrl = TextEditingController();
  final _guardianEmailCtrl = TextEditingController();

  String _programme = 'Diploma in Information Technology';
  String _academicStatus = 'enrolled';
  String _accountStatus = 'active';
  String? _semesterId;
  String? _avatarDataUrl;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.semesters.isNotEmpty) {
      _semesterId = widget.semesters.first['id'] as String?;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _matricCtrl.dispose();
    _passwordCtrl.dispose();
    _icCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _sponsorCtrl.dispose();
    _guardianNameCtrl.dispose();
    _guardianRelCtrl.dispose();
    _guardianPhoneCtrl.dispose();
    _guardianEmailCtrl.dispose();
    super.dispose();
  }

  void _generateSyntheticPassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
    final rng = Random.secure();
    final suffix = List.generate(8, (_) => chars[rng.nextInt(chars.length)]).join();
    setState(() => _passwordCtrl.text = 'Umc!$suffix');
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final created = await widget.repository.createSyntheticStudent({
        'displayName': _nameCtrl.text.trim(),
        'matricNumber': _matricCtrl.text.trim(),
        'password': _passwordCtrl.text,
        'contactEmail': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'icNumberMasked': _icCtrl.text.trim(),
        'programme': _programme,
        'academicStatus': _academicStatus,
        'currentSemesterId': _semesterId,
        'sponsor': _sponsorCtrl.text.trim(),
        'status': _accountStatus,
        if (_avatarDataUrl != null) 'avatarDataUrl': _avatarDataUrl,
        'guardian': {
          'name': _guardianNameCtrl.text.trim(),
          'relationship': _guardianRelCtrl.text.trim(),
          'phone': _guardianPhoneCtrl.text.trim(),
          'email': _guardianEmailCtrl.text.trim(),
        },
      });
      if (!mounted) return;
      widget.onSaved({
        ...created,
        'initialPassword': _passwordCtrl.text,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Failed to create student: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: widget.onCancel,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back to Student Management'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Add New Student',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Create a synthetic student profile and provision their Firebase Auth account (enrollment is assigned separately).',
            style: TextStyle(color: AppColors.slate, fontSize: 14),
          ),
          const SizedBox(height: 20),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13),
              ),
            ),
          ],
          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              SizedBox(
                width: 540,
                child: adminSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'A. Student Information',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _AdminAvatarPickerRow(
                        displayName: _nameCtrl.text.trim().isEmpty
                            ? 'S'
                            : _nameCtrl.text.trim(),
                        avatarDataUrl: _avatarDataUrl,
                        onPick: () async {
                          final picked = await pickWebAvatarDataUrl();
                          if (picked != null && mounted) {
                            setState(() => _avatarDataUrl = picked);
                          }
                        },
                        onClear: _avatarDataUrl == null
                            ? null
                            : () => setState(() => _avatarDataUrl = null),
                      ),
                      const SizedBox(height: 18),
                      _field(
                        controller: _nameCtrl,
                        label: 'Full Name',
                        hint: 'e.g. Aina Sofea',
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      _field(
                        controller: _matricCtrl,
                        label: 'Matric Number',
                        hint: 'e.g. DIT2026005',
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      _field(
                        controller: _emailCtrl,
                        label: 'Contact Email (synthetic)',
                        hint: 'e.g. student@example.com',
                      ),
                      const SizedBox(height: 16),
                      AdminModalRow(
                        left: _field(
                          controller: _phoneCtrl,
                          label: 'Phone Number',
                          hint: 'e.g. +60 12-000 0005',
                        ),
                        right: _field(
                          controller: _icCtrl,
                          label: 'Masked IC (optional)',
                          hint: 'e.g. ••••••-••-0005',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 540,
                child: adminSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'B. Academic & Account Provisioning',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      AdminLabeledField(
                        label: 'Programme',
                        child: DropdownButtonFormField<String>(
                          initialValue: _programme,
                          isExpanded: true,
                          decoration: adminInputDecoration(),
                          items: const [
                            DropdownMenuItem(
                              value: 'Diploma in Information Technology',
                              child: Text('Diploma in Information Technology'),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _programme = v ?? _programme),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AdminModalRow(
                        left: AdminLabeledField(
                          label: 'Academic Status',
                          child: DropdownButtonFormField<String>(
                            initialValue: _academicStatus,
                            isExpanded: true,
                            decoration: adminInputDecoration(),
                            items: const [
                              DropdownMenuItem(
                                value: 'enrolled',
                                child: Text('Enrolled'),
                              ),
                              DropdownMenuItem(
                                value: 'on_leave',
                                child: Text('On Leave'),
                              ),
                              DropdownMenuItem(
                                value: 'graduated',
                                child: Text('Graduated'),
                              ),
                            ],
                            onChanged: (v) => setState(
                              () => _academicStatus = v ?? 'enrolled',
                            ),
                          ),
                        ),
                        right: AdminLabeledField(
                          label: 'Account Status',
                          child: DropdownButtonFormField<String>(
                            initialValue: _accountStatus,
                            isExpanded: true,
                            decoration: adminInputDecoration(),
                            items: const [
                              DropdownMenuItem(
                                value: 'active',
                                child: Text('Active'),
                              ),
                              DropdownMenuItem(
                                value: 'inactive',
                                child: Text('Inactive'),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _accountStatus = v ?? 'active'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (widget.semesters.isNotEmpty) ...[
                        AdminLabeledField(
                          label: 'Current Semester',
                          child: DropdownButtonFormField<String>(
                            initialValue: _semesterId,
                            isExpanded: true,
                            decoration: adminInputDecoration(),
                            items: widget.semesters
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s['id'] as String,
                                    child: Text(
                                      (s['displayName'] as String?) ??
                                          s['id'] as String,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setState(() => _semesterId = v),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _field(
                        controller: _sponsorCtrl,
                        label: 'Sponsor (optional)',
                        hint: 'e.g. PTPTN',
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: _field(
                              controller: _passwordCtrl,
                              label: 'Initial Synthetic Password (Auth only)',
                              hint: 'Min. 6 characters',
                              required: true,
                              minLength: 6,
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: _generateSyntheticPassword,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('Generate'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 540,
                child: adminSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'C. Parent / Guardian Information (Optional)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      AdminModalRow(
                        left: _field(
                          controller: _guardianNameCtrl,
                          label: 'Guardian Name',
                          hint: 'e.g. Nadia Sofea',
                        ),
                        right: _field(
                          controller: _guardianRelCtrl,
                          label: 'Relationship',
                          hint: 'e.g. Mother / Father',
                        ),
                      ),
                      const SizedBox(height: 16),
                      AdminModalRow(
                        left: _field(
                          controller: _guardianPhoneCtrl,
                          label: 'Guardian Phone',
                          hint: 'e.g. +60 12-000 1005',
                        ),
                        right: _field(
                          controller: _guardianEmailCtrl,
                          label: 'Guardian Email',
                          hint: 'e.g. guardian@example.com',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          adminSurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Password is stored only in Firebase Authentication and never written to Firestore.',
                    style: TextStyle(color: AppColors.slate, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 16),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(100, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      key: const ValueKey('admin-save-student-button'),
                      onPressed: _saving ? null : _submit,
                      style: adminPrimaryButtonStyle(),
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Text('Save Student'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool required = false,
    int minLength = 0,
  }) {
    return AdminLabeledField(
      label: label,
      requiredField: required,
      child: TextFormField(
        controller: controller,
        decoration: adminInputDecoration(hintText: hint),
        validator: (value) {
          final trimmed = value?.trim() ?? '';
          if (required && trimmed.isEmpty) return 'Required';
          if (minLength > 0 && trimmed.length < minLength) {
            return 'At least $minLength characters required';
          }
          return null;
        },
      ),
    );
  }
}

/// Student Profile view matching PDF Page 16 with Edit Profile & status toggle.
class AdminStudentProfileView extends StatefulWidget {
  const AdminStudentProfileView({
    required this.repository,
    required this.studentUid,
    required this.onBack,
    this.initialStudent,
    this.initialEnrollments,
    super.key,
  });

  final AdminRepository repository;
  final String studentUid;
  final VoidCallback onBack;
  final AdminUserRecord? initialStudent;
  final List<Map<String, dynamic>>? initialEnrollments;

  @override
  State<AdminStudentProfileView> createState() =>
      _AdminStudentProfileViewState();
}

class _AdminStudentProfileViewState extends State<AdminStudentProfileView> {
  AdminStudentProfileDetail? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialStudent != null) {
      _detail = AdminStudentProfileDetail(
        student: widget.initialStudent!,
        enrollments: widget.initialEnrollments ?? const [],
      );
      _loading = false;
    }
    _load();
  }

  Future<void> _load() async {
    final hasCached = _detail != null;
    if (!hasCached) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final detail = await widget.repository.getStudentProfile(widget.studentUid);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!hasCached) {
        setState(() {
          _error = 'Unable to load student profile: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleStatus() async {
    final student = _detail?.student;
    if (student == null) return;
    final nextStatus = student.status == 'active' ? 'inactive' : 'active';
    await widget.repository.updateUserStatus(
      targetUid: student.uid,
      status: nextStatus,
    );
    await _load();
  }

  Future<void> _uploadAvatar() async {
    final student = _detail?.student;
    if (student == null) return;
    final picked = await pickWebAvatarDataUrl();
    if (picked == null || !mounted) return;
    try {
      await widget.repository.updateStudentProfile({
        'studentUid': student.uid,
        'avatarDataUrl': picked,
      });
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Student profile photo updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update photo: $e')),
      );
    }
  }

  Future<void> _resetStudentPassword() async {
    final student = _detail?.student;
    if (student == null) return;
    final pwCtrl = TextEditingController();
    final saved = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: 'Reset Student Password',
        subtitle:
            'Set a new Firebase Auth password for ${student.displayName} (${(student.matricNumber ?? '').toUpperCase()}).',
        icon: Icons.lock_reset_outlined,
        primaryLabel: 'Reset Password',
        maxWidth: 500,
        onSubmit: () => Navigator.pop(ctx, true),
        child: AdminLabeledField(
          label: 'New Password',
          requiredField: true,
          child: TextField(
            controller: pwCtrl,
            decoration: adminInputDecoration(
              hintText: 'Minimum 6 characters',
              helperText:
                  'Share this temporary password directly with the student.',
            ),
          ),
        ),
      ),
    );
    if (saved == true && pwCtrl.text.trim().length >= 6) {
      try {
        await widget.repository.resetUserPassword(
          targetUid: student.uid,
          newPassword: pwCtrl.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password reset for ${student.displayName}.'),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reset password: $e')),
        );
      }
    }
    pwCtrl.dispose();
  }

  Future<void> _editProfile() async {
    final student = _detail?.student;
    if (student == null) return;
    final nameCtrl = TextEditingController(text: student.displayName);
    final phoneCtrl = TextEditingController(text: student.phone ?? '');
    final emailCtrl = TextEditingController(text: student.contactEmail ?? '');
    final sponsorCtrl = TextEditingController(text: student.sponsor ?? '');
    var avatarDataUrl = student.avatarDataUrl;
    var avatarChanged = false;

    final saved = await showAdminFormModal<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AdminFormModal(
          title: 'Edit Student Profile',
          subtitle:
              'Update student contact details, sponsor, and circular profile photo.',
          icon: Icons.person_outline,
          primaryLabel: 'Save Changes',
          onSubmit: () => Navigator.pop(context, true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AdminAvatarPickerRow(
                displayName: nameCtrl.text.trim().isEmpty
                    ? student.displayName
                    : nameCtrl.text.trim(),
                avatarDataUrl: avatarDataUrl,
                onPick: () async {
                  final picked = await pickWebAvatarDataUrl();
                  if (picked != null) {
                    setLocal(() {
                      avatarDataUrl = picked;
                      avatarChanged = true;
                    });
                  }
                },
                onClear: avatarDataUrl == null
                    ? null
                    : () => setLocal(() {
                        avatarDataUrl = null;
                        avatarChanged = true;
                      }),
              ),
              const SizedBox(height: 18),
              AdminLabeledField(
                label: 'Full Name',
                requiredField: true,
                child: TextField(
                  controller: nameCtrl,
                  decoration: adminInputDecoration(hintText: 'Student full name'),
                ),
              ),
              const SizedBox(height: 16),
              AdminLabeledField(
                label: 'Contact Email',
                child: TextField(
                  controller: emailCtrl,
                  decoration: adminInputDecoration(
                    hintText: 'e.g. student@example.com',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Phone Number',
                  child: TextField(
                    controller: phoneCtrl,
                    decoration: adminInputDecoration(
                      hintText: 'e.g. +60 12-000 0000',
                    ),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'Sponsor',
                  child: TextField(
                    controller: sponsorCtrl,
                    decoration: adminInputDecoration(hintText: 'e.g. PTPTN'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) {
      await widget.repository.updateStudentProfile({
        'studentUid': student.uid,
        'displayName': nameCtrl.text.trim(),
        'contactEmail': emailCtrl.text.trim(),
        'phone': phoneCtrl.text.trim(),
        'sponsor': sponsorCtrl.text.trim(),
        if (avatarChanged) 'avatarDataUrl': avatarDataUrl,
      });
      await _load();
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    sponsorCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_error != null || _detail == null) {
      return adminSurfaceCard(child: Text(_error ?? 'Student not found.'));
    }

    final student = _detail!.student;
    final guardian = student.guardian;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back to Student Management'),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _uploadAvatar,
                    icon: const Icon(Icons.photo_camera_outlined, size: 16),
                    label: const Text('Upload Photo'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('admin-reset-student-password'),
                    onPressed: _resetStudentPassword,
                    icon: const Icon(Icons.lock_reset_outlined, size: 16),
                    label: const Text('Reset Password'),
                  ),
                  OutlinedButton(
                    onPressed: _toggleStatus,
                    child: Text(
                      student.status == 'active'
                          ? 'Deactivate Account'
                          : 'Activate Account',
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _editProfile,
                    style: adminPrimaryButtonStyle(),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Profile'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        adminSurfaceCard(
          child: Row(
            children: [
              _AdminStudentAvatar(
                displayName: student.displayName,
                avatarDataUrl: student.avatarDataUrl,
                radius: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          student.displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 10),
                        adminStatusBadge(student.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(student.matricNumber ?? '-').toUpperCase()} · ${student.programme ?? 'Diploma in Information Technology'}',
                      style: const TextStyle(color: AppColors.slate, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 520,
              child: adminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Personal Information',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _kv('Matric Number', (student.matricNumber ?? '-').toUpperCase()),
                    _kv('Login Alias', student.email),
                    _kv('Contact Email', student.contactEmail ?? 'Not provided'),
                    _kv('Phone Number', student.phone ?? 'Not provided'),
                    _kv('IC Number (Restricted)', student.icNumberMasked ?? 'Not provided'),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 520,
              child: adminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Academic & Account Information',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _kv('Programme', student.programme ?? 'Diploma in Information Technology'),
                    _kv('Academic Status', student.academicStatus ?? 'enrolled'),
                    _kv('Current Semester', student.currentSemesterId ?? 'Unassigned'),
                    _kv('Sponsor', student.sponsor ?? 'Not provided'),
                    _kv('Enrolled Courses', '${_detail!.enrollments.length}'),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 520,
              child: adminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Parent / Guardian Information',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _kv('Guardian Name', (guardian?['name'] as String?) ?? 'Not provided'),
                    _kv('Relationship', (guardian?['relationship'] as String?) ?? 'Not provided'),
                    _kv('Guardian Phone', (guardian?['phone'] as String?) ?? 'Not provided'),
                    _kv('Guardian Email', (guardian?['email'] as String?) ?? 'Not provided'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.slate, fontSize: 13)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminStudentAvatar extends StatelessWidget {
  const _AdminStudentAvatar({
    required this.displayName,
    required this.avatarDataUrl,
    this.radius = 28,
  });

  final String displayName;
  final String? avatarDataUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bytes = decodeBase64OrDataUrl(avatarDataUrl);
    if (bytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFEFF6FF),
        backgroundImage: MemoryImage(bytes),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFEFF6FF),
      child: Text(
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S',
        style: TextStyle(
          color: kAdminPrimaryBlue,
          fontSize: radius * 0.72,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AdminAvatarPickerRow extends StatelessWidget {
  const _AdminAvatarPickerRow({
    required this.displayName,
    required this.avatarDataUrl,
    required this.onPick,
    this.onClear,
  });

  final String displayName;
  final String? avatarDataUrl;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          _AdminStudentAvatar(
            displayName: displayName,
            avatarDataUrl: avatarDataUrl,
            radius: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Student Profile Photo',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  avatarDataUrl != null
                      ? 'Photo attached (auto-resized 256x256 JPEG)'
                      : 'Optional JPG, PNG, or WebP circular avatar',
                  style: const TextStyle(color: AppColors.slate, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.upload_outlined, size: 16),
            label: Text(avatarDataUrl != null ? 'Change' : 'Upload'),
          ),
          if (onClear != null) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Remove photo',
              onPressed: onClear,
              icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFDC2626)),
            ),
          ],
        ],
      ),
    );
  }
}
