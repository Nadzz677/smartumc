import 'package:flutter/material.dart';

import '../../core/authentication/auth_service.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/widgets/smart_umc_app_icon.dart';

enum WebPortalRoleTab { superAdmin, lecturer }

/// Split-screen Web Administration & Lecturer Portal Login (PDF Pages 1 & 6).
/// Uses solid SmartUMC primary blue (#1A6EBF) for primary CTAs and active states.
class WebPortalLoginScreen extends StatefulWidget {
  const WebPortalLoginScreen({
    required this.authService,
    this.message,
    super.key,
  });

  final AuthService authService;
  final String? message;

  @override
  State<WebPortalLoginScreen> createState() => _WebPortalLoginScreenState();
}

class _WebPortalLoginScreenState extends State<WebPortalLoginScreen> {
  static const _primaryBlue = Color(0xFF1A6EBF);
  static const _primaryBlueDark = Color(0xFF155A9E);

  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  WebPortalRoleTab _selectedRole = WebPortalRoleTab.superAdmin;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.message;
  }

  @override
  void didUpdateWidget(covariant WebPortalLoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message != oldWidget.message && widget.message != null) {
      _errorMessage = widget.message;
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await widget.authService.loginStaff(
        email: _identifierController.text,
        password: _passwordController.text,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to sign in with those credentials.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('web-portal-login-screen'),
      backgroundColor: AppColors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          if (!isWide) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  _buildBrandPanel(compact: true),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: _buildLoginForm(),
                  ),
                ],
              ),
            );
          }

          return Row(
            children: [
              Expanded(flex: 5, child: _buildBrandPanel(compact: false)),
              Expanded(
                flex: 6,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 48,
                      vertical: 32,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: _buildLoginForm(),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBrandPanel({required bool compact}) {
    return ClipRect(
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2B75E8),
              Color(0xFF1E54B7),
              Color(0xFF153A8A),
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _LoginGridPainter()),
            ),
            Positioned(
              top: -80,
              right: -70,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withValues(alpha: 0.06),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -28,
              bottom: compact ? 20 : 185,
              child: Transform.rotate(
                angle: -0.22,
                child: Container(
                  width: 220,
                  height: 170,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    color: AppColors.white.withValues(alpha: 0.055),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.10),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: -60,
              bottom: -65,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withValues(alpha: 0.055),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.09),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 24 : 48,
                vertical: compact ? 32 : 44,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SmartUmcAppIcon(size: 48, borderRadius: 12),
                      const SizedBox(width: 14),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SmartUMC',
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Universiti Sultan Azlan Shah',
                            style: TextStyle(
                              color: Color(0xFFDCEBFF),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (compact) const SizedBox(height: 24) else const Spacer(flex: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: AppColors.white,
                          size: 14,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'ADMINISTRATION PORTAL',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Welcome to SmartUMC',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unified Campus Administration & Academic Management Portal for Universiti Sultan Azlan Shah.',
                    style: TextStyle(
                      color: Color(0xFFE2EEFF),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  if (!compact) ...[
                    const Spacer(flex: 3),
                    const _PortalHighlightCard(
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Secure Role-Based Access',
                      subtitle: 'Separate workspaces for Admins and Lecturers.',
                    ),
                    const SizedBox(height: 12),
                    const _PortalHighlightCard(
                      icon: Icons.qr_code_2_outlined,
                      title: 'Real-Time Attendance & Scheduling',
                      subtitle: 'Live QR attendance sessions and timetable updates.',
                    ),
                    const SizedBox(height: 12),
                    const _PortalHighlightCard(
                      icon: Icons.storage_outlined,
                      title: 'Centralized Academic Records',
                      subtitle: 'Students, courses, and results in one place.',
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    final isAdmin = _selectedRole == WebPortalRoleTab.superAdmin;
    final identifierLabel =
        isAdmin ? 'Admin ID or Email' : 'Staff ID or University Email';
    const identifierHint = 'Enter your ID/Email';
    final ctaLabel = isAdmin ? 'Sign In as Admin' : 'Sign In as Lecturer';

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'PORTAL ACCESS',
            style: TextStyle(
              color: _primaryBlue,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Sign in to your account',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select your role and enter your university credentials.',
            style: TextStyle(color: AppColors.slate, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _RoleTogglePill(
                    key: const ValueKey('portal-role-super-admin'),
                    icon: Icons.shield_outlined,
                    label: 'Admin',
                    selected: isAdmin,
                    onTap: () => setState(() {
                      _selectedRole = WebPortalRoleTab.superAdmin;
                      _errorMessage = null;
                    }),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _RoleTogglePill(
                    key: const ValueKey('portal-role-lecturer'),
                    icon: Icons.school_outlined,
                    label: 'Lecturer',
                    selected: !isAdmin,
                    onTap: () => setState(() {
                      _selectedRole = WebPortalRoleTab.lecturer;
                      _errorMessage = null;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            identifierLabel,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: const ValueKey('portal-identifier-field'),
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            decoration: InputDecoration(
              hintText: identifierHint,
              prefixIcon: const Icon(Icons.mail_outline, size: 20),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _primaryBlue, width: 1.8),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter your email or staff ID.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Password',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: const ValueKey('portal-password-field'),
            controller: _passwordController,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'Enter your password',
              prefixIcon: const Icon(Icons.lock_outline, size: 20),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _primaryBlue, width: 1.8),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Enter your password.';
              }
              return null;
            },
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            key: const ValueKey('portal-sign-in-button'),
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: _primaryBlue,
              disabledBackgroundColor: _primaryBlueDark.withValues(alpha: 0.65),
              foregroundColor: AppColors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ctaLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 12),
          const Text(
            'Need access? Contact IT Support & System Administration (05-7732 311).',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.slate, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _RoleTogglePill extends StatelessWidget {
  const _RoleTogglePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF1A6EBF) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.white : AppColors.slate,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.white : AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PortalHighlightCard extends StatelessWidget {
  const _PortalHighlightCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFDCEBFF),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    const step = 44.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
