import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/authentication/auth_service.dart';
import '../../core/authentication/matric_identity.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_radii.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/design_system/widgets/app_card.dart';
import '../../core/design_system/widgets/app_text_field.dart';
import '../../core/design_system/widgets/login_background.dart';
import '../../core/design_system/widgets/smart_umc_app_icon.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.authService,
    this.message,
    super.key,
  });

  final AuthService authService;
  final String? message;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identityController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _identityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.authService.loginStudent(
        matricNumber: _identityController.text,
        password: _passwordController.text,
      );
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to sign in with those credentials.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validateIdentity(String? value) {
    try {
      MatricIdentity.normalize(value ?? '');
    } on FormatException {
      return 'Enter a valid matric number.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LoginBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final topInset = MediaQuery.paddingOf(context).top;
              final headerTop = (36 - topInset).clamp(16.0, 36.0);
              final contentWidth = math.min(constraints.maxWidth, 440.0);

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: contentWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: headerTop),
                          Center(
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.brandCyan.withValues(
                                      alpha: 0.08,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: SmartUmcAppIcon(
                                  size: 108,
                                  borderRadius: 24,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'SmartUMC',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(
                                  color: AppColors.brandNavy,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w700,
                                  height: 1.18,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Your campus, connected.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: AppColors.brandCyan,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _loginCard(context),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _loginCard(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      color: AppColors.white.withValues(alpha: 0.24),
      borderColor: AppColors.white.withValues(alpha: 0.45),
      borderRadius: AppRadii.card,
      blurSigma: 16,
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Welcome Back',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Log in to access your student portal.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Matric Number',
                hint: 'Enter your matric number',
                controller: _identityController,
                leadingAsset: 'assets/design/login/user_icon.svg',
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.username],
                validator: _validateIdentity,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Password',
                hint: 'Enter your password',
                controller: _passwordController,
                leadingIcon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: Color(0xFF5A7A9A),
                ),
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                trailing: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() {
                    _obscurePassword = !_obscurePassword;
                  }),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: const Color(0xFF5A7A9A),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your password.'
                    : null,
              ),
              if (widget.message != null || _error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _errorMessage(context, _error ?? widget.message!),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Log In'),
                            const SizedBox(width: AppSpacing.xs),
                            SvgPicture.asset(
                              'assets/design/login/login_arrow.svg',
                              width: 19,
                              height: 19,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text.rich(
                TextSpan(
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.body,
                    fontSize: 12,
                  ),
                  children: const [
                    TextSpan(text: 'Need help? Contact '),
                    TextSpan(
                      text: 'UMC Support',
                      style: TextStyle(
                        color: AppColors.actionBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxs),
              const Text(
                '05-7732 311 | 05-7732 601',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.body, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorMessage(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.errorContainer.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Text(message, style: TextStyle(color: colors.onErrorContainer)),
    );
  }
}
