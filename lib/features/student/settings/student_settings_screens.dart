import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design_system/app_colors.dart';
import '../attendance/attendance_location_service.dart';
import '../portal/student_portal_models.dart';
import '../portal/student_portal_repository.dart';
import '../student_routes.dart';
import '../widgets/student_page_scaffold.dart';
import 'student_settings_controller.dart';
import 'student_settings_widgets.dart';

typedef DeviceSettingsOpener = Future<bool> Function();
typedef TelUrlLauncher = Future<bool> Function(Uri uri);

const _deviceSettingsChannel = MethodChannel('smartumc/device_settings');

Future<bool> _defaultDeviceSettingsOpener() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return false;
  }
  try {
    final opened = await _deviceSettingsChannel.invokeMethod<bool>(
      'openAppSettings',
    );
    return opened ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

Future<bool> _defaultTelLauncher(Uri uri) => launchUrl(uri);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.onOpen,
    required this.onLogout,
    super.key,
  });

  final ValueChanged<String> onOpen;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final signOutFg = isDark
        ? const Color(0xFFF87171)
        : const Color(0xFFDC2626);
    final signOutBg = isDark
        ? const Color(0xFF2B1416)
        : const Color(0xFFFEF2F2);
    final signOutHoverBg = isDark
        ? const Color(0xFF3B1A1D)
        : const Color(0xFFFEE2E2);
    final signOutBorder = isDark
        ? const Color(0xFF7F1D1D)
        : const Color(0xFFFECACA);

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-settings'),
      title: 'Settings',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SettingsSectionLabel('Preferences'),
          const SizedBox(height: 8),
          SettingsSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-appearance'),
                  icon: LucideIcons.sun,
                  iconBackground: isDark
                      ? const Color(0xFF172B44)
                      : const Color(0xFFEFF6FF),
                  iconColor: isDark ? AppColors.darkCyan : AppColors.actionBlue,
                  title: 'Appearance',
                  subtitle: 'Theme and display preferences',
                  onTap: () => onOpen(StudentRoutes.appearance),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: AppColors.dividerOf(context),
                ),
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-notifications'),
                  icon: LucideIcons.bell,
                  iconBackground: isDark
                      ? const Color(0xFF2B2224)
                      : const Color(0xFFFFF7ED),
                  iconColor: isDark
                      ? const Color(0xFFFB923C)
                      : const Color(0xFFEA580C),
                  title: 'Notifications',
                  subtitle: 'Manage alerts and reminders',
                  onTap: () => onOpen(StudentRoutes.notifications),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SettingsSectionLabel('Privacy & Security'),
          const SizedBox(height: 8),
          SettingsSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-location-privacy'),
                  icon: LucideIcons.mapPin,
                  iconBackground: isDark
                      ? const Color(0xFF123328)
                      : const Color(0xFFECFDF5),
                  iconColor: isDark
                      ? const Color(0xFF34D399)
                      : const Color(0xFF059669),
                  title: 'Location & Privacy',
                  subtitle: 'Location access and attendance privacy',
                  onTap: () => onOpen(StudentRoutes.locationPrivacy),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: AppColors.dividerOf(context),
                ),
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-security-password'),
                  icon: LucideIcons.shield,
                  iconBackground: isDark
                      ? const Color(0xFF3B1818)
                      : const Color(0xFFFEF2F2),
                  iconColor: isDark
                      ? const Color(0xFFF87171)
                      : const Color(0xFFDC2626),
                  title: 'Security & Password',
                  subtitle: 'Password and account security',
                  onTap: () => onOpen(StudentRoutes.securityPassword),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SettingsSectionLabel('Support'),
          const SizedBox(height: 8),
          SettingsSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-help-support'),
                  icon: LucideIcons.circleHelp,
                  iconBackground: isDark
                      ? const Color(0xFF172B44)
                      : const Color(0xFFEFF6FF),
                  iconColor: isDark ? AppColors.darkCyan : AppColors.brandCyan,
                  title: 'Help & Support',
                  subtitle: 'FAQs and technical assistance',
                  onTap: () => onOpen(StudentRoutes.helpSupport),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: AppColors.dividerOf(context),
                ),
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-about'),
                  icon: LucideIcons.info,
                  iconBackground: isDark
                      ? const Color(0xFF23254A)
                      : const Color(0xFFF5F3FF),
                  iconColor: isDark
                      ? const Color(0xFFA78BFA)
                      : const Color(0xFF6D28D9),
                  title: 'About SmartUMC',
                  subtitle: 'App version and information',
                  onTap: () => onOpen(StudentRoutes.about),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ShadButton.outline(
            key: const ValueKey('settings-sign-out'),
            width: double.infinity,
            height: 48,
            backgroundColor: signOutBg,
            hoverBackgroundColor: signOutHoverBg,
            foregroundColor: signOutFg,
            hoverForegroundColor: signOutFg,
            decoration: ShadDecoration(
              border: ShadBorder.all(
                color: signOutBorder,
                width: 1,
                radius: BorderRadius.circular(16),
              ),
            ),
            onPressed: onLogout,
            leading: Icon(LucideIcons.logOut, size: 17, color: signOutFg),
            child: Text(
              'Sign Out',
              style: TextStyle(
                color: signOutFg,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsMenuRow extends StatelessWidget {
  const _SettingsMenuRow({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.mutedOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({this.controller, super.key});

  final StudentSettingsController? controller;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  StudentSettingsController? _ownedController;

  StudentSettingsController get _controller =>
      widget.controller ?? (_ownedController ??= StudentSettingsController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SettingsScaffold(
          screenKey: const ValueKey('student-screen-notifications'),
          title: 'Notifications',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Keep up with your academic life.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.mutedOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionLabel('Notification preferences'),
              const SizedBox(height: 10),
              SettingsSurfaceCard(
                child: Column(
                  children: [
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-university-bulletins'),
                      title: 'University bulletins',
                      subtitle: 'Official university-wide news and memos.',
                      value: _controller.universityBulletins,
                      onChanged: _controller.setUniversityBulletins,
                    ),
                    Divider(height: 24, color: AppColors.dividerOf(context)),
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-club-bulletins'),
                      title: 'Club bulletins',
                      subtitle: 'Events, workshops, and news from student clubs.',
                      value: _controller.clubBulletins,
                      onChanged: _controller.setClubBulletins,
                    ),
                    Divider(height: 24, color: AppColors.dividerOf(context)),
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-schedule'),
                      title: 'Class schedule changes',
                      subtitle: 'Updates to class times and rooms.',
                      value: _controller.classScheduleChanges,
                      onChanged: _controller.setClassScheduleChanges,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationToggleRow extends StatelessWidget {
  const _NotificationToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkOf(context),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.mutedOf(context),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              toggled: value,
              label: title,
              child: Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeThumbColor: AppColors.white,
                activeTrackColor: AppColors.brandCyan,
                inactiveThumbColor: AppColors.white,
                inactiveTrackColor: const Color(0xFFE2E8F0),
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({
    this.controller,
    this.onOpenCalendar,
    super.key,
  });

  final StudentSettingsController? controller;
  final VoidCallback? onOpenCalendar;

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  StudentSettingsController? _ownedController;

  StudentSettingsController get _controller =>
      widget.controller ?? (_ownedController ??= StudentSettingsController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final selected = _controller.themePreference;

        return SettingsScaffold(
          screenKey: const ValueKey('student-screen-appearance'),
          title: 'Appearance',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose how SmartUMC looks on your device.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.mutedOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionLabel('App theme'),
              const SizedBox(height: 10),
              _ThemeOptionCard(
                key: const ValueKey('appearance-option-light'),
                title: 'Light',
                subtitle: 'A bright, clear everyday view.',
                iconAsset: 'assets/design/settings/appearance_sun.svg',
                selected: selected == StudentThemePreference.light,
                onTap: () =>
                    _controller.setThemePreference(StudentThemePreference.light),
              ),
              const SizedBox(height: 10),
              _ThemeOptionCard(
                key: const ValueKey('appearance-option-dark'),
                title: 'Dark',
                subtitle: 'A darker view for low light.',
                iconAsset: 'assets/design/settings/appearance_moon.svg',
                selected: selected == StudentThemePreference.dark,
                onTap: () =>
                    _controller.setThemePreference(StudentThemePreference.dark),
              ),
              const SizedBox(height: 10),
              _ThemeOptionCard(
                key: const ValueKey('appearance-option-system'),
                title: 'System Default',
                subtitle: 'Match your device appearance.',
                iconAsset: 'assets/design/settings/appearance_smartphone.svg',
                selected: selected == StudentThemePreference.system,
                onTap: () => _controller.setThemePreference(
                  StudentThemePreference.system,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Changes apply immediately across the app.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.mutedOf(context),
                  height: 1.4,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.title,
    required this.subtitle,
    required this.iconAsset,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final String iconAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    return Material(
      color: selected
          ? AppColors.paleSurfaceOf(context)
          : AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? accent : AppColors.borderOf(context),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.surfaceOf(context)
                      : AppColors.backgroundOf(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    iconAsset,
                    width: 20,
                    height: 20,
                    fit: BoxFit.contain,
                    colorFilter: isDark
                        ? ColorFilter.mode(accent, BlendMode.srcIn)
                        : null,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkOf(context),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.mutedOf(context),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _RadioDot(selected: selected, color: AppColors.brandCyan),
            ],
          ),
        ),
      ),
    );
  }
}

class LocationPrivacyScreen extends StatefulWidget {
  const LocationPrivacyScreen({
    this.controller,
    this.locationService,
    this.openDeviceSettings = _defaultDeviceSettingsOpener,
    super.key,
  });

  final StudentSettingsController? controller;
  final AttendanceLocationService? locationService;
  final DeviceSettingsOpener openDeviceSettings;

  @override
  State<LocationPrivacyScreen> createState() => _LocationPrivacyScreenState();
}

class _LocationPrivacyScreenState extends State<LocationPrivacyScreen> {
  late final AttendanceLocationService _locationService =
      widget.locationService ?? const GeolocatorAttendanceLocationService();
  LocationAccessState _locationState = LocationAccessState.unknown;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshStatus());
  }

  Future<void> _refreshStatus() async {
    final status = await _locationService.checkAccessState();
    if (!mounted) return;
    setState(() {
      _locationState = status;
      _checking = false;
    });
  }

  Future<void> _handleRequestPermission() async {
    setState(() => _checking = true);
    final status = await _locationService.requestAccess();
    if (!mounted) return;
    setState(() {
      _locationState = status;
      _checking = false;
    });
  }

  Future<void> _handleOpenDeviceSettings() async {
    final opened = await widget.openDeviceSettings();
    if (!opened && mounted) {
      _showSnack(
        context,
        'Open your device or browser settings to manage location permission.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final (
      statusLabel,
      statusBg,
      statusFg,
      statusGuidance,
    ) = switch (_locationState) {
      LocationAccessState.ready => (
        'Location Granted',
        isDark ? const Color(0xFF123328) : const Color(0xFFECFDF5),
        isDark ? const Color(0xFF34D399) : const Color(0xFF15803D),
        'Location is ready for physical-class QR scans.',
      ),
      LocationAccessState.denied => (
        'Permission Needed',
        isDark ? const Color(0xFF3A2416) : const Color(0xFFFFFBEB),
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        'Allow location access so physical-class QR scans can verify your location.',
      ),
      LocationAccessState.serviceDisabled => (
        'Location Services Off',
        isDark ? const Color(0xFF3A2416) : const Color(0xFFFFFBEB),
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        'Turn on GPS / location services on your device for physical-class QR scans.',
      ),
      LocationAccessState.deniedForever => (
        'Permission Denied',
        isDark ? const Color(0xFF3B1818) : const Color(0xFFFEF2F2),
        isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
        'Location access is blocked. Open device settings to allow it, or scan without location for your lecturer to review.',
      ),
      LocationAccessState.unknown => (
        _checking ? 'Checking Status...' : 'Status Unavailable',
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9),
        AppColors.mutedOf(context),
        'Unable to verify device location status right now.',
      ),
    };

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-location-privacy'),
      title: 'Location & Privacy',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Location access supports location verification during QR attendance.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.mutedOf(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          SettingsSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/design/settings/location_map_pin.svg',
                      width: 20,
                      height: 20,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Device Location Permission',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkOf(context),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('location-refresh-button'),
                      tooltip: 'Refresh status',
                      onPressed: _checking ? null : _refreshStatus,
                      icon: Icon(
                        Icons.refresh,
                        size: 20,
                        color: AppColors.accentOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('location-selected-state'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: statusFg,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusGuidance,
                        style: TextStyle(
                          fontSize: 12,
                          color: statusFg,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_locationState == LocationAccessState.denied) ...[
                  FilledButton(
                    key: const ValueKey('request-location-access-button'),
                    onPressed: _checking ? null : _handleRequestPermission,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandCyan,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Allow Location Access'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const ValueKey('open-device-settings-button'),
                    onPressed: _handleOpenDeviceSettings,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Open Device Settings'),
                  ),
                ] else
                  FilledButton(
                    key: const ValueKey('open-device-settings-button'),
                    onPressed: _handleOpenDeviceSettings,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandCyan,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Open Device Settings'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SettingsSectionLabel('Why location access matters'),
          const SizedBox(height: 8),
          SettingsSurfaceCard(
            child: Column(
              children: [
                _LocationInfoRow(
                  icon: Icons.qr_code_scanner,
                  title: 'Supports physical-class check-in',
                  subtitle:
                      'When you scan a QR code in a physical class, SmartUMC checks your location if available to help your lecturer verify attendance.',
                ),
                Divider(height: 24, color: AppColors.dividerOf(context)),
                _LocationInfoRow(
                  icon: Icons.verified_user_outlined,
                  title: 'No automatic rejection',
                  subtitle:
                      'If GPS is off or unavailable, your scan still goes through for your lecturer to review.',
                ),
                Divider(height: 24, color: AppColors.dividerOf(context)),
                _LocationInfoRow(
                  icon: Icons.lock_clock_outlined,
                  title: 'Checked only when scanning',
                  subtitle:
                      'SmartUMC only checks your location when you scan a QR code, never in the background.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationInfoRow extends StatelessWidget {
  const _LocationInfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.paleSurfaceOf(context),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.accentOf(context)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkOf(context),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedOf(context),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({
    this.controller,
    this.onContactAdministrator,
    this.onOpenSecurityPassword,
    this.onReportProblem,
    this.portalRepository,
    this.studentUid,
    super.key,
  });

  final StudentSettingsController? controller;
  final VoidCallback? onContactAdministrator;
  final VoidCallback? onOpenSecurityPassword;
  final VoidCallback? onReportProblem;
  final StudentPortalRepository? portalRepository;
  final String? studentUid;

  void _openReportProblem(BuildContext context) {
    if (onReportProblem != null) {
      onReportProblem!();
      return;
    }
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (routeContext, _, _) => StudentNavigationScope(
          onBack: () => Navigator.of(routeContext).pop(),
          child: ReportProblemScreen(
            controller: controller,
            portalRepository: portalRepository,
            onDone: () => Navigator.of(routeContext).pop(),
          ),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final faqTitleStyle = TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: ink,
      height: 1.4,
    );
    final faqBodyStyle = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      color: muted,
      height: 1.5,
    );

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-help-&-support'),
      title: 'Help & Support',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Find quick answers or get help from campus support.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          const SettingsSectionLabel('Frequently asked questions'),
          const SizedBox(height: 10),
          SettingsSurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ShadAccordion<String>(
              children: [
                ShadAccordionItem<String>(
                  value: 'qr-scan',
                  underlineTitleOnHover: false,
                  titleStyle: faqTitleStyle,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  title: const Text(
                    "Why can't I scan the attendance QR code?",
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Make sure camera permission is allowed, the QR code is still active, and you are scanning in clear lighting.',
                      style: faqBodyStyle,
                    ),
                  ),
                ),
                ShadAccordionItem<String>(
                  value: 'location',
                  underlineTitleOnHover: false,
                  titleStyle: faqTitleStyle,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  title: const Text('Why is my location not verified?'),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Check that location permission is allowed and GPS is turned on. Signal indoors can affect accuracy, so your lecturer can still review your scan.',
                      style: faqBodyStyle,
                    ),
                  ),
                ),
                ShadAccordionItem<String>(
                  value: 'login',
                  underlineTitleOnHover: false,
                  titleStyle: faqTitleStyle,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  title: const Text('What should I do if I cannot log in?'),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Double-check your matric number and password. If you still cannot sign in or forgot your password, contact UMC Support.',
                      style: faqBodyStyle,
                    ),
                  ),
                ),
                ShadAccordionItem<String>(
                  value: 'password',
                  underlineTitleOnHover: false,
                  titleStyle: faqTitleStyle,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  title: const Text('How can I reset or change my password?'),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Students cannot change passwords directly in SmartUMC. Open Settings > Security & Password to contact the university administrator.',
                          style: faqBodyStyle,
                        ),
                        if (onOpenSecurityPassword != null) ...[
                          const SizedBox(height: 8),
                          ShadButton.link(
                            key: const ValueKey('faq-password-link'),
                            padding: EdgeInsets.zero,
                            height: 28,
                            foregroundColor: accent,
                            onPressed: onOpenSecurityPassword,
                            trailing: Icon(
                              LucideIcons.chevronRight,
                              size: 14,
                              color: accent,
                            ),
                            child: Text(
                              'Open Security & Password',
                              style: TextStyle(
                                color: accent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                ShadAccordionItem<String>(
                  value: 'colors',
                  underlineTitleOnHover: false,
                  titleStyle: faqTitleStyle,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  title: const Text(
                    'What do the attendance status colours mean?',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Green means your location was traced during the scan, yellow means you scanned without location access, and red means no scan was recorded.',
                      style: faqBodyStyle,
                    ),
                  ),
                ),
                ShadAccordionItem<String>(
                  value: 'timetable',
                  underlineTitleOnHover: false,
                  titleStyle: faqTitleStyle,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  separator: const SizedBox.shrink(),
                  title: const Text(
                    'Where can I view my timetable and attendance records?',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Open the Activities tab at the bottom to see your class schedule, academic progress, academic calendar, and attendance history.',
                      style: faqBodyStyle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SettingsSectionLabel('Need more help?'),
          const SizedBox(height: 10),
          SettingsSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _HelpActionRow(
                  key: const ValueKey('help-contact-umc-support'),
                  icon: LucideIcons.messageCircle,
                  title: 'Contact UMC Support',
                  onTap:
                      onContactAdministrator ??
                      () => _showSnack(
                        context,
                        'UMC Support: 05-7732 311 | 05-7732 601',
                      ),
                ),
                Divider(height: 20, color: AppColors.dividerOf(context)),
                _HelpActionRow(
                  key: const ValueKey('help-report-technical-problem'),
                  icon: LucideIcons.wrench,
                  title: 'Report a Technical Problem',
                  onTap: () => _openReportProblem(context),
                ),
              ],
            ),
          ),
          if (portalRepository != null &&
              studentUid != null &&
              studentUid!.isNotEmpty) ...[
            const SizedBox(height: 14),
            const SettingsSectionLabel('My Support Tickets'),
            const SizedBox(height: 10),
            StreamBuilder<List<StudentSupportTicket>>(
              stream: portalRepository!.watchSupportTickets(studentUid!),
              builder: (context, snapshot) {
                final tickets =
                    snapshot.data ?? const <StudentSupportTicket>[];
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const SettingsSurfaceCard(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (tickets.isEmpty) {
                  return SettingsSurfaceCard(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'No support tickets submitted yet.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.mutedOf(context),
                      ),
                    ),
                  );
                }
                return SettingsSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < tickets.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 20,
                            color: AppColors.dividerOf(context),
                          ),
                        _SupportTicketTile(ticket: tickets[i]),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SupportTicketTile extends StatelessWidget {
  const _SupportTicketTile({required this.ticket});

  final StudentSupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final (badgeBg, badgeFg, label) = switch (ticket.status.toLowerCase()) {
      'resolved' => (
        isDark ? const Color(0xFF123328) : const Color(0xFFECFDF5),
        isDark ? const Color(0xFF34D399) : const Color(0xFF15803D),
        'RESOLVED',
      ),
      'in_progress' => (
        isDark ? const Color(0xFF3A2416) : const Color(0xFFFFFBEB),
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        'IN PROGRESS',
      ),
      _ => (
        isDark ? const Color(0xFF172B44) : const Color(0xFFEFF6FF),
        isDark ? AppColors.darkCyan : AppColors.actionBlue,
        'OPEN',
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              ticket.ticketCode,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accentOf(context),
              ),
            ),
            const Spacer(),
            ShadBadge.secondary(
              backgroundColor: badgeBg,
              hoverBackgroundColor: badgeBg,
              foregroundColor: badgeFg,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: badgeFg,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          ticket.subject,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.inkOf(context),
          ),
        ),
        if (ticket.description.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            ticket.description,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.mutedOf(context),
              height: 1.4,
            ),
          ),
        ],
        if (ticket.resolutionNote != null) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.paleSurfaceOf(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Admin response',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ticket.resolutionNote!,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.inkOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HelpActionRow extends StatelessWidget {
  const _HelpActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF172B44)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: AppColors.accentOf(context)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkOf(context),
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.mutedOf(context),
            ),
          ],
        ),
      ),
    );
  }
}

class ContactAdministratorScreen extends StatelessWidget {
  const ContactAdministratorScreen({
    this.telLauncher = _defaultTelLauncher,
    super.key,
  });

  static const primarySupportNumber = '05-7732 311';
  static const secondarySupportNumber = '05-7732 601';

  final TelUrlLauncher telLauncher;

  Future<void> _callSupport(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: '057732311');
    var launched = false;
    try {
      launched = await telLauncher(uri);
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      _showSnack(context, 'Unable to open phone dialer on this device.');
    }
  }

  Future<void> _copyNumber(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: primarySupportNumber));
    if (context.mounted) {
      _showSnack(context, 'Copied $primarySupportNumber to clipboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      screenKey: const ValueKey(
        'student-screen-contact-university-administrator',
      ),
      title: 'Contact University Administrator',
      body: SettingsSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Please use the official university contact number to request a password reset.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppColors.slate,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Official administrator phone number',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$primarySupportNumber | $secondarySupportNumber',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkOf(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('contact-admin-call'),
                    onPressed: () => _callSupport(context),
                    icon: const Icon(Icons.phone_outlined, size: 18),
                    label: const Text('Call Support'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandCyan,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('contact-admin-copy'),
                    onPressed: () => _copyNumber(context),
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text('Copy Number'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dedicated full-screen page for students to report a technical problem
/// with a visual [ShadSelect] category picker and spacious description input.
class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({
    this.controller,
    this.portalRepository,
    this.onDone,
    super.key,
  });

  final StudentSettingsController? controller;
  final StudentPortalRepository? portalRepository;
  final VoidCallback? onDone;

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  static const _categories = <({String value, String subtitle, IconData icon})>[
    (
      value: 'QR Attendance',
      subtitle: 'Scanning, camera, or location check-in',
      icon: LucideIcons.qrCode,
    ),
    (
      value: 'Timetable',
      subtitle: 'Class times, venues, or subjects',
      icon: LucideIcons.calendarDays,
    ),
    (
      value: 'Login & Account',
      subtitle: 'Sign-in, profile, or password access',
      icon: LucideIcons.shield,
    ),
    (
      value: 'Quick Links',
      subtitle: 'Student portal or LMS links',
      icon: LucideIcons.externalLink,
    ),
    (
      value: 'Other',
      subtitle: 'General app issue or feedback',
      icon: LucideIcons.circleHelp,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  String _category = 'QR Attendance';
  bool _submitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  ({String value, String subtitle, IconData icon}) _categoryMeta(String value) {
    return _categories.firstWhere(
      (c) => c.value == value,
      orElse: () => _categories.first,
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    final description = _descriptionController.text.trim();
    widget.controller?.recordIssueReport(
      category: _category,
      description: description,
    );

    final repo = widget.portalRepository;
    if (repo == null) {
      if (mounted) {
        _showSnack(
          context,
          'Report saved locally. Online issue submission is not connected yet.',
        );
        widget.onDone?.call();
      }
      return;
    }

    setState(() => _submitting = true);
    try {
      final ticketCode = await repo.submitSupportTicket(
        subject: '$_category issue',
        description: description,
        category: _category,
      );
      if (mounted) {
        _showSnack(
          context,
          'Support ticket submitted ($ticketCode). Campus IT will review it.',
        );
        widget.onDone?.call();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        _showSnack(
          context,
          'Unable to submit support ticket right now. Please try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final border = AppColors.borderOf(context);

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-report-technical-problem'),
      title: 'Report a Technical Problem',
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Let campus IT know what went wrong so we can fix it quickly.',
              style: TextStyle(fontSize: 14, color: muted, height: 1.45),
            ),
            const SizedBox(height: 16),
            const SettingsSectionLabel('Issue details'),
            const SizedBox(height: 10),
            ShadCard(
              padding: const EdgeInsets.all(18),
              radius: BorderRadius.circular(20),
              backgroundColor: AppColors.surfaceOf(context),
              border: ShadBorder.all(
                color: isDark
                    ? AppColors.darkBorder
                    : border.withValues(alpha: 0.8),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Problem Category',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) => ShadSelect<String>(
                      key: const ValueKey('report-problem-category'),
                      initialValue: _category,
                      minWidth: constraints.maxWidth,
                      maxWidth: constraints.maxWidth,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: ShadDecoration(
                        color: AppColors.paleSurfaceOf(context),
                        border: ShadBorder.all(
                          color: border,
                          width: 1,
                          radius: BorderRadius.circular(14),
                        ),
                      ),
                      trailing: Icon(
                        LucideIcons.chevronDown,
                        size: 18,
                        color: muted,
                      ),
                      selectedOptionBuilder: (context, value) {
                        final meta = _categoryMeta(value);
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceOf(context),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(meta.icon, size: 16, color: accent),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                meta.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: ink,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                      options: _categories.map((cat) {
                        return ShadOption<String>(
                          value: cat.value,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.paleSurfaceOf(context),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(cat.icon, size: 16, color: accent),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      cat.value,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      cat.subtitle,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _category = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Problem Description',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const ValueKey('report-problem-description'),
                    controller: _descriptionController,
                    minLines: 5,
                    maxLines: 8,
                    textInputAction: TextInputAction.newline,
                    style: TextStyle(fontSize: 14, color: ink, height: 1.45),
                    decoration: InputDecoration(
                      hintText:
                          'Describe what happened, which screen you were on, and any error message you saw...',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: AppColors.paleSurfaceOf(context),
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accent, width: 1.5),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a short description.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your report will appear under My Support Tickets once submitted.',
                    style: TextStyle(fontSize: 12, color: muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ShadButton(
              key: const ValueKey('report-problem-submit'),
              width: double.infinity,
              height: 48,
              enabled: !_submitting,
              backgroundColor: AppColors.brandCyan,
              hoverBackgroundColor: AppColors.actionBlue,
              foregroundColor: AppColors.white,
              decoration: ShadDecoration(
                border: ShadBorder.all(
                  color: Colors.transparent,
                  width: 0,
                  radius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _submit,
              leading: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(LucideIcons.send, size: 16, color: Colors.white),
              child: Text(
                _submitting ? 'Submitting...' : 'Submit Report',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (widget.onDone != null) ...[
              const SizedBox(height: 10),
              ShadButton.outline(
                width: double.infinity,
                height: 46,
                enabled: !_submitting,
                foregroundColor: ink,
                decoration: ShadDecoration(
                  border: ShadBorder.all(
                    color: border,
                    width: 1,
                    radius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: widget.onDone,
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected, required this.color});

  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                ),
              ),
            )
          : null,
    );
  }
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
}
