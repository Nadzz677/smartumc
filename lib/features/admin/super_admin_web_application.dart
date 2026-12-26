import 'package:flutter/material.dart';

import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_user.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/widgets/smart_umc_app_icon.dart';
import 'admin_form_modal.dart';
import 'admin_models.dart';
import 'admin_portal_views.dart';
import 'admin_repository.dart';
import 'admin_student_views.dart';

/// Super Admin Web Workspace matching the 16-page SmartUMC Administration Portal
/// reference with crisp SmartUMC primary blue (#1A6EBF) active states and CTAs.
class SuperAdminWebApplication extends StatefulWidget {
  const SuperAdminWebApplication({
    required this.user,
    required this.authService,
    this.repository,
    super.key,
  });

  final AuthUser user;
  final AuthService authService;
  final AdminRepository? repository;

  @override
  State<SuperAdminWebApplication> createState() =>
      _SuperAdminWebApplicationState();
}

class _SuperAdminWebApplicationState extends State<SuperAdminWebApplication> {
  static const _baseNavItems = <(String, IconData)>[
    ('Dashboard Overview', Icons.grid_view_rounded),
    ('Student Management', Icons.people_outline),
    ('Lecturer Management', Icons.school_outlined),
    ('Academic Management', Icons.menu_book_outlined),
    ('Course Registration', Icons.assignment_outlined),
    ('Academic Results', Icons.bar_chart_outlined),
    ('Class Scheduling', Icons.calendar_today_outlined),
    ('Bulletin Management', Icons.campaign_outlined),
    ('Academic Calendar', Icons.event_note_outlined),
  ];

  static const _superAdminOnlyNavItems = <(String, IconData)>[
    ('Admin Management', Icons.admin_panel_settings_outlined),
    ('Audit Logs', Icons.history_outlined),
  ];

  bool get _isSuperAdmin => widget.user.role.isSuperAdmin;

  List<(String, IconData)> get _navItems => _isSuperAdmin
      ? [..._baseNavItems, ..._superAdminOnlyNavItems]
      : _baseNavItems;

  late final AdminRepository _repository =
      widget.repository ?? FirebaseAdminRepository();

  int _selectedSection = 0;
  bool _addingStudent = false;
  String? _selectedStudentUid;

  final _studentSearchCtrl = TextEditingController();
  final _auditSearchCtrl = TextEditingController();
  String _studentStatusFilter = 'all';

  AdminDashboardOverview? _overview;
  AdminUserListResult _studentsResult = const AdminUserListResult(
    users: [],
    total: 0,
    active: 0,
    inactive: 0,
  );
  List<AdminUserRecord> _lecturers = const [];
  List<AdminUserRecord> _admins = const [];
  List<Map<String, dynamic>> _auditLogs = const [];
  AdminPortalCatalog _catalog = const AdminPortalCatalog(
    semesters: [],
    courses: [],
    offerings: [],
    enrollments: [],
    bulletins: [],
    calendarEvents: [],
    academicResults: [],
    supportTickets: [],
  );

  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _studentSearchCtrl.dispose();
    _auditSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final hasOverview = _overview != null;
    setState(() {
      _loading = !hasOverview;
      _refreshing = hasOverview;
      _error = null;
    });
    try {
      final overviewFuture = _repository.getDashboardOverview().then((value) {
        if (!mounted) return;
        setState(() {
          _overview = value;
          _loading = false;
        });
      });

      final studentsFuture = _repository
          .listUsers(role: 'student')
          .then((value) {
        if (!mounted) return;
        setState(() => _studentsResult = value);
      });

      final lecturersFuture =
          _repository.listUsers(role: 'lecturer').then((value) {
        if (!mounted) return;
        setState(() => _lecturers = value.users);
      });

      final catalogFuture = _repository.loadPortalCatalog().then((value) {
        if (!mounted) return;
        setState(() => _catalog = value);
      });

      final extraFutures = <Future<void>>[
        overviewFuture,
        studentsFuture,
        lecturersFuture,
        catalogFuture,
        if (_isSuperAdmin)
          _repository.listUsers(role: 'admin').then((value) {
            if (!mounted) return;
            setState(() => _admins = value.users);
          }),
        if (_isSuperAdmin)
          _repository.listAuditLogs().then((value) {
            if (!mounted) return;
            setState(() => _auditLogs = value);
          }),
      ];

      await Future.wait(extraFutures);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load administration data: $e';
        _loading = false;
        _refreshing = false;
      });
    }
  }

  void _selectSection(int index) {
    if (_selectedSection == index &&
        !_addingStudent &&
        _selectedStudentUid == null) {
      return;
    }
    setState(() {
      _selectedSection = index;
      _addingStudent = false;
      _selectedStudentUid = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sectionTitle = _navItems[_selectedSection].$1;
    final adminName = widget.user.displayName?.trim().isNotEmpty == true
        ? widget.user.displayName!
        : 'Administrator';

    return Scaffold(
      key: const ValueKey('super-admin-web-app'),
      backgroundColor: const Color(0xFFF5F7FA),
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(sectionTitle, adminName),
                if (_refreshing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: kAdminPrimaryBlue,
                    backgroundColor: Color(0xFFE2E8F0),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 170),
                    reverseDuration: const Duration(milliseconds: 110),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        fit: StackFit.expand,
                        alignment: Alignment.topCenter,
                        children: <Widget>[
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      );
                    },
                    transitionBuilder: (child, animation) => RepaintBoundary(
                      child: FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.988,
                            end: 1.0,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(
                        'admin-view-$_selectedSection-$_addingStudent-$_selectedStudentUid-${_loading ? 'loading' : 'ready'}',
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: _buildBody(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
            child: Row(
              children: const [
                SmartUmcAppIcon(size: 36, borderRadius: 9),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SmartUMC',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Administration Portal',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.slate, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              children: [
                _sidebarGroupLabel('OVERVIEW'),
                _buildSidebarItem(0),
                const SizedBox(height: 12),
                _sidebarGroupLabel('PEOPLE & ACADEMICS'),
                for (var i = 1; i <= 6; i++) _buildSidebarItem(i),
                const SizedBox(height: 12),
                _sidebarGroupLabel('CAMPUS & GOVERNANCE'),
                for (var i = 7; i < _navItems.length; i++) _buildSidebarItem(i),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, size: 18, color: kAdminPrimaryBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isSuperAdmin ? 'Super Admin workspace' : 'Admin workspace',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _isSuperAdmin
                            ? 'Full governance & audit access'
                            : 'University administration',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.slate, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarGroupLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.slate,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSidebarItem(int i) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: _selectedSection == i
              ? kAdminPrimaryBlue
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            key: ValueKey('admin-nav-$i'),
            borderRadius: BorderRadius.circular(10),
            onTap: () => _selectSection(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              child: Row(
                children: [
                  Icon(
                    _navItems[i].$2,
                    size: 18,
                    color: _selectedSection == i
                        ? AppColors.white
                        : AppColors.slate,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _navItems[i].$1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _selectedSection == i
                            ? AppColors.white
                            : AppColors.ink,
                        fontSize: 13,
                        fontWeight: _selectedSection == i
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(String title, String adminName) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_isSuperAdmin ? 'Super Admin' : 'Admin'} > $title',
                style: const TextStyle(color: AppColors.slate, fontSize: 12),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Refresh data',
                onPressed: _loadAll,
                icon: const Icon(Icons.refresh, size: 20),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    adminName,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _isSuperAdmin ? 'Super Admin' : 'Admin',
                    style: const TextStyle(color: AppColors.slate, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              portalSignOutButton(
                key: const ValueKey('admin-sign-out'),
                onPressed: _confirmSignOut,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(64),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_error != null) {
      return adminSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadAll,
              style: adminPrimaryButtonStyle(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_selectedSection == 0) return _buildOverview();
    if (_selectedSection == 1) {
      if (_addingStudent) {
        return AdminAddStudentView(
          repository: _repository,
          semesters: _catalog.semesters,
          onCancel: () => setState(() => _addingStudent = false),
          onSaved: (created) async {
            setState(() => _addingStudent = false);
            await _loadAll();
            if (!mounted) return;
            await showAdminFormModal<void>(
              context: context,
              builder: (ctx) => AdminFormModal(
                title: 'Student Account Created',
                subtitle:
                    'Save these initial login credentials before closing this dialog.',
                icon: Icons.verified_user_outlined,
                primaryLabel: 'Done',
                cancelLabel: 'Close',
                maxWidth: 520,
                onSubmit: () => Navigator.pop(ctx),
                child: AdminFormSection(
                  title:
                      '${created['displayName']} (${created['matricNumber']})',
                  subtitle: 'Initial password shown once only',
                  icon: Icons.key_outlined,
                  child: SelectableText(
                    'Initial Password: ${created['initialPassword']}',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      }
      if (_selectedStudentUid != null) {
        final cachedMatches = _studentsResult.users
            .where((s) => s.uid == _selectedStudentUid)
            .toList();
        final initialEnrollments = _catalog.enrollments
            .where((e) => e['studentUid'] == _selectedStudentUid)
            .toList();
        return AdminStudentProfileView(
          repository: _repository,
          studentUid: _selectedStudentUid!,
          initialStudent:
              cachedMatches.isNotEmpty ? cachedMatches.first : null,
          initialEnrollments: initialEnrollments,
          onBack: () {
            setState(() => _selectedStudentUid = null);
            _loadAll();
          },
        );
      }
      return _buildStudentManagement();
    }

    if (_isSuperAdmin && _selectedSection == 9) {
      return _buildAdminManagement();
    }
    if (_isSuperAdmin && _selectedSection == 10) {
      return _buildAuditLogs();
    }

    return AdminPortalSectionView(
      sectionIndex: _selectedSection,
      repository: _repository,
      catalog: _catalog,
      students: _studentsResult.users,
      lecturers: _lecturers,
      onRefresh: _loadAll,
    );
  }

  Widget _buildAdminManagement() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Admin Management',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Create managed admin accounts, reset admin passwords, or remove admin access (Super Admin only).',
                    style: TextStyle(color: AppColors.slate, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            FilledButton.icon(
              key: const ValueKey('admin-create-admin-cta'),
              style: adminPrimaryButtonStyle(),
              onPressed: _openCreateAdminDialog,
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Add New Admin'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: _admins.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No managed admin accounts created yet. Click "Add New Admin" to provision one.',
                  ),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Admin Name')),
                    DataColumn(label: Text('Admin ID')),
                    DataColumn(label: Text('Department')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: _admins.map((a) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            a.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text(a.staffId ?? a.email)),
                        DataCell(Text(a.department ?? 'Administration')),
                        DataCell(adminStatusBadge(a.status)),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    _openResetAdminPasswordDialog(a),
                                child: const Text('Reset Password'),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await _repository.deleteAdminAccount(a.uid);
                                  await _loadAll();
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB91C1C),
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildAuditLogs() {
    final query = _auditSearchCtrl.text.trim().toLowerCase();
    final filteredLogs = query.isEmpty
        ? _auditLogs
        : _auditLogs.where((log) {
            final hay = [
              log['actorName'],
              log['actorRole'],
              log['action'],
              log['summary'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Audit Logs',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Immutable activity trail of administrative actions across the portal (Super Admin only).',
          style: TextStyle(color: AppColors.slate, fontSize: 14),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: TextField(
            controller: _auditSearchCtrl,
            decoration: adminInputDecoration(
              hintText: 'Filter logs by actor, action, or summary...',
              prefixIcon: const Icon(Icons.search, size: 20),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 16),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filteredLogs.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No administrative actions match your filter.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Timestamp')),
                    DataColumn(label: Text('Actor')),
                    DataColumn(label: Text('Role')),
                    DataColumn(label: Text('Action')),
                    DataColumn(label: Text('Summary')),
                  ],
                  rows: filteredLogs.map((log) {
                    return DataRow(
                      cells: [
                        DataCell(Text((log['createdAt'] as String?) ?? '-')),
                        DataCell(
                          Text(
                            (log['actorName'] as String?) ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(
                          adminStatusBadge(
                            (log['actorRole'] as String?) ?? 'admin',
                          ),
                        ),
                        DataCell(Text((log['action'] as String?) ?? '-')),
                        DataCell(Text((log['summary'] as String?) ?? '-')),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Future<void> _openCreateAdminDialog() async {
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'Administration');
    final pwCtrl = TextEditingController(text: 'AdminPass123!');
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: 'Add New Admin',
        subtitle:
            'Create a managed university administrator account with portal access.',
        icon: Icons.admin_panel_settings_outlined,
        primaryLabel: 'Create Admin',
        onSubmit: () => Navigator.pop(ctx, true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminLabeledField(
              label: 'Full Name',
              requiredField: true,
              child: TextField(
                controller: nameCtrl,
                decoration: adminInputDecoration(hintText: 'e.g. Siti Nurhaliza'),
              ),
            ),
            const SizedBox(height: 16),
            AdminModalRow(
              left: AdminLabeledField(
                label: 'Admin ID',
                requiredField: true,
                child: TextField(
                  controller: idCtrl,
                  decoration: adminInputDecoration(hintText: 'e.g. ADM001'),
                ),
              ),
              right: AdminLabeledField(
                label: 'Department',
                child: TextField(
                  controller: deptCtrl,
                  decoration: adminInputDecoration(
                    hintText: 'e.g. Administration',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AdminLabeledField(
              label: 'Initial Password',
              requiredField: true,
              child: TextField(
                controller: pwCtrl,
                decoration: adminInputDecoration(
                  hintText: 'Minimum 6 characters',
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _repository.createSyntheticAdmin({
        'displayName': nameCtrl.text.trim(),
        'staffId': idCtrl.text.trim(),
        'department': deptCtrl.text.trim(),
        'password': pwCtrl.text,
      });
      await _loadAll();
    }
    nameCtrl.dispose();
    idCtrl.dispose();
    deptCtrl.dispose();
    pwCtrl.dispose();
  }

  Future<void> _openResetAdminPasswordDialog(AdminUserRecord admin) async {
    final pwCtrl = TextEditingController();
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: 'Reset Admin Password',
        subtitle: 'Set a new password for ${admin.displayName}.',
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
              hintText: 'Enter at least 6 characters',
            ),
          ),
        ),
      ),
    );
    if (ok == true && pwCtrl.text.length >= 6) {
      await _repository.resetAdminPassword(
        targetUid: admin.uid,
        newPassword: pwCtrl.text,
      );
      await _loadAll();
    }
    pwCtrl.dispose();
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showPortalSignOutDialog(context);
    if (confirmed) {
      await widget.authService.logout();
    }
  }

  Widget _buildOverview() {
    final overview = _overview!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome back, Administrator',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your central workspace for university administration.',
          style: TextStyle(color: AppColors.slate, fontSize: 14),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Total Students',
                value: '${overview.totalStudents}',
                subtitle: '${overview.activeStudents} active accounts',
                icon: Icons.people_outline,
              ),
            ),
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Total Lecturers',
                value: '${overview.totalLecturers}',
                subtitle: '${overview.activeLecturers} active teaching staff',
                icon: Icons.school_outlined,
              ),
            ),
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Active Courses',
                value: '${overview.activeCourses}',
                subtitle: '${overview.totalOfferings} scheduled offerings',
                icon: Icons.menu_book_outlined,
              ),
            ),
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Current Semester',
                value: overview.currentSemester?.academicSession ?? 'Not set',
                subtitle: overview.currentSemester?.displayName ?? 'No semesters seeded',
                icon: Icons.calendar_today_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Actions',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Common administrative tasks at a glance.',
                style: TextStyle(color: AppColors.slate, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  _AdminQuickActionButton(
                    icon: Icons.person_add_outlined,
                    title: 'Add New Student',
                    subtitle: 'Provision student account',
                    primary: true,
                    accentColor: kAdminPrimaryBlue,
                    accentTint: const Color(0xFFEFF6FF),
                    onTap: () => setState(() {
                      _selectedSection = 1;
                      _addingStudent = true;
                    }),
                  ),
                  _AdminQuickActionButton(
                    icon: Icons.school_outlined,
                    title: 'Manage Lecturers',
                    subtitle: 'Faculty & staff records',
                    accentColor: const Color(0xFF4F46E5),
                    accentTint: const Color(0xFFEEF2FF),
                    onTap: () => _selectSection(2),
                  ),
                  _AdminQuickActionButton(
                    icon: Icons.menu_book_outlined,
                    title: 'Manage Courses',
                    subtitle: 'DIT course catalogue',
                    accentColor: const Color(0xFF059669),
                    accentTint: const Color(0xFFECFDF5),
                    onTap: () => _selectSection(3),
                  ),
                  _AdminQuickActionButton(
                    icon: Icons.campaign_outlined,
                    title: 'Publish Announcement',
                    subtitle: 'University & club bulletins',
                    accentColor: const Color(0xFFEA580C),
                    accentTint: const Color(0xFFFFF7ED),
                    onTap: () => _selectSection(7),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recently Added Students',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: () => _selectSection(1),
                    child: const Text('View all students >'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (overview.recentStudents.isEmpty)
                const Text('No students added yet.')
              else
                adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Student Name')),
                    DataColumn(label: Text('Matric Number')),
                    DataColumn(label: Text('Programme')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: overview.recentStudents.map((s) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            s.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text((s.matricNumber ?? '-').toUpperCase())),
                        DataCell(
                          Text(
                            s.programme ??
                                'Diploma in Information Technology',
                          ),
                        ),
                        DataCell(adminStatusBadge(s.status)),
                      ],
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStudentManagement() {
    final query = _studentSearchCtrl.text.trim().toLowerCase();
    final filteredStudents = _studentsResult.users.where((s) {
      if (_studentStatusFilter != 'all' && s.status != _studentStatusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      final hay = [
        s.displayName,
        s.matricNumber,
        s.contactEmail,
        s.email,
        s.programme,
      ].whereType<String>().join(' ').toLowerCase();
      return hay.contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Student Management',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Manage student profiles and account information.',
                    style: TextStyle(color: AppColors.slate, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            FilledButton.icon(
              key: const ValueKey('admin-add-student-cta'),
              style: adminPrimaryButtonStyle(),
              onPressed: () => setState(() => _addingStudent = true),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add New Student'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Total Students',
                value: '${_studentsResult.total}',
                subtitle: 'Registered student records',
                icon: Icons.people_outline,
              ),
            ),
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Active Students',
                value: '${_studentsResult.active}',
                subtitle: 'Active student accounts',
                icon: Icons.check_circle_outline,
              ),
            ),
            SizedBox(
              width: 245,
              child: adminStatCard(
                label: 'Inactive Students',
                value: '${_studentsResult.inactive}',
                subtitle: 'Deactivated accounts',
                icon: Icons.block_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _studentSearchCtrl,
                  decoration: adminInputDecoration(
                    hintText: 'Search by student name or matric number...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _studentStatusFilter,
                  isExpanded: true,
                  decoration: adminInputDecoration(),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All statuses')),
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactive'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _studentStatusFilter = v ?? 'all'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filteredStudents.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No student records match your filter.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Student Name')),
                    DataColumn(label: Text('Matric Number')),
                    DataColumn(label: Text('Programme')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Account Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filteredStudents.map((s) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            s.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text((s.matricNumber ?? '-').toUpperCase())),
                        DataCell(
                          Text(
                            s.programme ??
                                'Diploma in Information Technology',
                          ),
                        ),
                        DataCell(Text(s.contactEmail ?? s.email)),
                        DataCell(adminStatusBadge(s.status)),
                        DataCell(
                          TextButton(
                            onPressed: () =>
                                setState(() => _selectedStudentUid = s.uid),
                            child: const Text('View Profile'),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _AdminQuickActionButton extends StatelessWidget {
  const _AdminQuickActionButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.accentTint,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color accentTint;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final bg = primary ? kAdminPrimaryBlue : const Color(0xFFF8FAFC);
    final border = primary ? kAdminPrimaryBlue : const Color(0xFFE2E8F0);
    final iconBg = primary ? Colors.white.withValues(alpha: 0.18) : accentTint;
    final iconFg = primary ? AppColors.white : accentColor;
    final titleColor = primary ? AppColors.white : AppColors.ink;
    final subtitleColor =
        primary ? const Color(0xFFDCEBFF) : AppColors.slate;

    return SizedBox(
      width: 236,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          hoverColor: primary
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFEFF6FF),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 19, color: iconFg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: subtitleColor, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
