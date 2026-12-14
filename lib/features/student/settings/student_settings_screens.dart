import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design_system/app_colors.dart';
import '../student_routes.dart';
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
                  iconAsset: 'assets/design/settings/settings_sun.svg',
                  iconBackground: const Color(0xFFEFF6FF),
                  title: 'Appearance',
                  subtitle: 'Theme and display preferences',
                  onTap: () => onOpen(StudentRoutes.appearance),
                ),
                const Divider(
                  height: 1,
                  indent: 72,
                  color: Color(0xFFF1F5F9),
                ),
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-notifications'),
                  iconAsset: 'assets/design/settings/settings_bell.svg',
                  iconBackground: const Color(0xFFFFF7ED),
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
                  iconAsset: 'assets/design/settings/settings_map_pin.svg',
                  iconBackground: const Color(0xFFECFDF5),
                  title: 'Location & Privacy',
                  subtitle: 'Location access and attendance privacy',
                  onTap: () => onOpen(StudentRoutes.locationPrivacy),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-security-password'),
                  iconAsset: 'assets/design/settings/settings_shield.svg',
                  iconBackground: const Color(0xFFFEF2F2),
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
                  iconAsset: 'assets/design/settings/settings_help_circle.svg',
                  iconBackground: const Color(0xFFEFF6FF),
                  title: 'Help & Support',
                  subtitle: 'FAQs and technical assistance',
                  onTap: () => onOpen(StudentRoutes.helpSupport),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _SettingsMenuRow(
                  key: const ValueKey('settings-row-about'),
                  iconAsset: 'assets/design/settings/settings_info.svg',
                  iconBackground: const Color(0xFFF5F3FF),
                  title: 'About SmartUMC',
                  subtitle: 'App version and information',
                  onTap: () => onOpen(StudentRoutes.about),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 2,
                  offset: Offset(4, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: const ValueKey('settings-sign-out'),
                onTap: onLogout,
                borderRadius: BorderRadius.circular(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SvgPicture.asset(
                            'assets/design/settings/settings_log_out.svg',
                            width: 18,
                            height: 18,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const Text(
                          'Sign Out',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
    required this.iconAsset,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final String iconAsset;
  final Color iconBackground;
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
                child: Center(
                  child: SvgPicture.asset(
                    iconAsset,
                    width: 22,
                    height: 22,
                    fit: BoxFit.contain,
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
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SvgPicture.asset(
                'assets/design/settings/link_next_slate.svg',
                width: 18,
                height: 18,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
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
              const Text(
                'Keep up with your academic life.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.slate,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: SettingsSectionLabel('Notification preferences'),
                  ),
                  TextButton(
                    key: const ValueKey('notifications-reset-defaults'),
                    onPressed: () {
                      _controller.resetNotificationDefaults();
                      _showSnack(
                        context,
                        'Notification preferences reset to defaults.',
                      );
                    },
                    child: const Text('Reset defaults'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SettingsSurfaceCard(
                child: Column(
                  children: [
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-announcements'),
                      title: 'Academic announcements',
                      subtitle: 'University and course notices.',
                      value: _controller.academicAnnouncements,
                      onChanged: _controller.setAcademicAnnouncements,
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-schedule'),
                      title: 'Class schedule changes',
                      subtitle: 'Updates to class times and rooms.',
                      value: _controller.classScheduleChanges,
                      onChanged: _controller.setClassScheduleChanges,
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-attendance'),
                      title: 'Attendance reminders',
                      subtitle: 'Reminders for upcoming QR attendance.',
                      value: _controller.attendanceReminders,
                      onChanged: _controller.setAttendanceReminders,
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _NotificationToggleRow(
                      key: const ValueKey('notif-toggle-deadlines'),
                      title: 'Academic deadlines',
                      subtitle: 'Assignments and key academic dates.',
                      value: _controller.academicDeadlines,
                      onChanged: _controller.setAcademicDeadlines,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Preferences are saved for this session. Push notification delivery is not connected yet.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.slate,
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
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.slate,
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
        final platformDark =
            MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        final previewDark = switch (selected) {
          StudentThemePreference.light => false,
          StudentThemePreference.dark => true,
          StudentThemePreference.system => platformDark,
        };
        final previewLabel = switch (selected) {
          StudentThemePreference.light => 'LIGHT · SAMPLE',
          StudentThemePreference.dark => 'DARK · SAMPLE',
          StudentThemePreference.system => 'SYSTEM · SAMPLE',
        };

        return SettingsScaffold(
          screenKey: const ValueKey('student-screen-appearance'),
          title: 'Appearance',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Choose how SmartUMC looks on your device.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.slate,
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
              const SizedBox(height: 16),
              const SettingsSectionLabel('Appearance preview'),
              const SizedBox(height: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: previewDark ? AppColors.ink : AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: previewDark
                        ? const Color(0xFF334155)
                        : AppColors.divider.withValues(alpha: 0.55),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 4,
                      offset: Offset(4, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SmartUMC',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: previewDark
                                ? AppColors.white
                                : AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            previewLabel,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: previewDark
                                  ? const Color(0xFF38BDF8)
                                  : AppColors.brandCyan,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: previewDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MY CLASS SCHEDULE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: previewDark
                                  ? const Color(0xFF38BDF8)
                                  : AppColors.brandCyan,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Database Systems',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: previewDark
                                  ? AppColors.white
                                  : AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'DIT 2033 · Lab B2 · 9:00–11:00 AM',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: previewDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.slate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      key: const ValueKey('appearance-preview-calendar'),
                      onTap: widget.onOpenCalendar ??
                          () => _showSnack(
                                context,
                                'Academic Calendar opens from Activities.',
                              ),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              'assets/design/settings/appearance_calendar_days.svg',
                              width: 18,
                              height: 18,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'View your academic calendar',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: previewDark
                                      ? AppColors.white
                                      : AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Sample preferences only. Preview updates for this session; full-app dark theme persistence is not enabled yet.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.slate,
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
    return Material(
      color: selected ? const Color(0xFFEFF6FF) : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.brandCyan : const Color(0xFFE2E8F0),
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
                  color: selected ? AppColors.white : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    iconAsset,
                    width: 20,
                    height: 20,
                    fit: BoxFit.contain,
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
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.slate,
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
    this.openDeviceSettings = _defaultDeviceSettingsOpener,
    super.key,
  });

  final StudentSettingsController? controller;
  final DeviceSettingsOpener openDeviceSettings;

  @override
  State<LocationPrivacyScreen> createState() => _LocationPrivacyScreenState();
}

class _LocationPrivacyScreenState extends State<LocationPrivacyScreen> {
  StudentSettingsController? _ownedController;

  StudentSettingsController get _controller =>
      widget.controller ?? (_ownedController ??= StudentSettingsController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final selected = _controller.sampleLocationState;
        final (
          selectedLabel,
          selectedBg,
          selectedFg,
          guidance,
        ) = switch (selected) {
          SampleLocationPermissionState.granted => (
            'Granted',
            const Color(0xFFECFDF5),
            const Color(0xFF15803D),
            'Physical-class QR scans can attach a location reading when available.',
          ),
          SampleLocationPermissionState.notGranted => (
            'Not Granted',
            const Color(0xFFFFFBEB),
            const Color(0xFFB45309),
            'SmartUMC prompts or submits without location; missing GPS alone does not auto-reject.',
          ),
          SampleLocationPermissionState.denied => (
            'Permission Denied',
            const Color(0xFFFEF2F2),
            const Color(0xFFB91C1C),
            'Submissions are recorded without location and remain open for lecturer review.',
          ),
        };

        final unselected = SampleLocationPermissionState.values
            .where((state) => state != selected)
            .toList(growable: false);

        return SettingsScaffold(
          screenKey: const ValueKey('student-screen-location-privacy'),
          title: 'Location & Privacy',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Location access supports location verification during QR attendance.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.slate,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              SettingsSurfaceCard(
                padding: const EdgeInsets.all(14),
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
                        const Expanded(
                          child: Text(
                            'Location permission',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'SAMPLE STATES · NOT DEVICE STATUS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      key: const ValueKey('location-selected-state'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selectedBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _RadioDot(
                                selected: true,
                                color: selectedFg,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  selectedLabel,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: selectedFg,
                                  ),
                                ),
                              ),
                              Text(
                                'Selected sample',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  color: selectedFg,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            guidance,
                            style: TextStyle(
                              fontSize: 11,
                              color: selectedFg,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (var i = 0; i < unselected.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _UnselectedLocationChip(
                              state: unselected[i],
                              onTap: () => _controller.setSampleLocationState(
                                unselected[i],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 40,
                      child: FilledButton(
                        key: const ValueKey('open-device-settings-button'),
                        onPressed: _handleOpenDeviceSettings,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brandCyan,
                          minimumSize: const Size.fromHeight(40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        child: const Text('Open Device Settings'),
                      ),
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

class _UnselectedLocationChip extends StatelessWidget {
  const _UnselectedLocationChip({required this.state, required this.onTap});

  final SampleLocationPermissionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = switch (state) {
      SampleLocationPermissionState.granted => 'Granted',
      SampleLocationPermissionState.notGranted => 'Not Granted',
      SampleLocationPermissionState.denied => 'Permission Denied',
    };
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        key: ValueKey('location-sample-${state.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Row(
            children: [
              const _RadioDot(
                selected: false,
                color: Color(0xFF94A3B8),
                size: 12,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.slate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({
    this.controller,
    this.onContactAdministrator,
    this.onOpenSecurityPassword,
    super.key,
  });

  final StudentSettingsController? controller;
  final VoidCallback? onContactAdministrator;
  final VoidCallback? onOpenSecurityPassword;

  Future<void> _openReportProblemSheet(BuildContext context) async {
    final result = await showModalBottomSheet<({String category, String description})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ReportProblemSheet(),
    );

    if (result != null) {
      controller?.recordIssueReport(
        category: result.category,
        description: result.description,
      );
      if (context.mounted) {
        _showSnack(
          context,
          'Report saved for this session. Backend issue submission is not connected yet.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-help-&-support'),
      title: 'Help & Support',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Quick answers for your campus app.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.slate,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          const SettingsSectionLabel('Frequently asked questions'),
          const SizedBox(height: 10),
          SettingsSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _FaqBlock(
                  question: "Why can't I scan the attendance QR code?",
                  answer:
                      'Allow camera access, use a valid active QR code and scan in good lighting.',
                ),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                const _FaqBlock(
                  question: 'Why is my location not verified?',
                  answer:
                      'Check location permission. Device/OS accuracy varies and verification is not guaranteed.',
                ),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                const _FaqBlock(
                  question: 'What should I do if I cannot log in?',
                  answer:
                      'Verify your student credentials, then use an approved university support channel.',
                ),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                InkWell(
                  key: const ValueKey('faq-password-link'),
                  onTap: onOpenSecurityPassword,
                  borderRadius: BorderRadius.circular(8),
                  child: const _FaqBlock(
                    question: 'How can I update my password?',
                    answer: 'Go to Settings > Security & Password.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SettingsSectionLabel('Need more help?'),
          const SizedBox(height: 10),
          SettingsSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _HelpActionRow(
                  key: const ValueKey('help-contact-umc-support'),
                  iconAsset: 'assets/design/settings/help_message_circle.svg',
                  title: 'Contact UMC Support',
                  onTap:
                      onContactAdministrator ??
                      () => _showSnack(
                        context,
                        'UMC Support: 05-7732 311 | 05-7732 601',
                      ),
                ),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                _HelpActionRow(
                  key: const ValueKey('help-report-technical-problem'),
                  iconAsset: 'assets/design/settings/help_wrench.svg',
                  title: 'Report a Technical Problem',
                  onTap: () => _openReportProblemSheet(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqBlock extends StatelessWidget {
  const _FaqBlock({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          answer,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppColors.slate,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _HelpActionRow extends StatelessWidget {
  const _HelpActionRow({
    required this.iconAsset,
    required this.title,
    required this.onTap,
    super.key,
  });

  final String iconAsset;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.asset(
                  iconAsset,
                  width: 20,
                  height: 20,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SvgPicture.asset(
              'assets/design/settings/link_next_slate.svg',
              width: 18,
              height: 18,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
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
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Official administrator phone number',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '$primarySupportNumber | $secondarySupportNumber',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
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

class _ReportProblemSheet extends StatefulWidget {
  const _ReportProblemSheet();

  @override
  State<_ReportProblemSheet> createState() => _ReportProblemSheetState();
}

class _ReportProblemSheetState extends State<_ReportProblemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  String _category = 'QR Attendance';

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Report a Technical Problem',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Describe the issue you encountered in the student app.',
                style: TextStyle(fontSize: 13, color: AppColors.slate),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(
                    value: 'QR Attendance',
                    child: Text('QR Attendance'),
                  ),
                  DropdownMenuItem(
                    value: 'Timetable',
                    child: Text('Timetable'),
                  ),
                  DropdownMenuItem(
                    value: 'Login & Account',
                    child: Text('Login & Account'),
                  ),
                  DropdownMenuItem(
                    value: 'Quick Links',
                    child: Text('Quick Links'),
                  ),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('report-problem-description'),
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Problem description',
                  hintText: 'What happened and which screen were you on?',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a short description.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('report-problem-submit'),
                      onPressed: () {
                        if (!_formKey.currentState!.validate()) return;
                        Navigator.pop(context, (
                          category: _category,
                          description: _descriptionController.text,
                        ));
                      },
                      child: const Text('Submit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({
    required this.selected,
    required this.color,
    this.size = 20,
  });

  final bool selected;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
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
                width: size * 0.5,
                height: size * 0.5,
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
