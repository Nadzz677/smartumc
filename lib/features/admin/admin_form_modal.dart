import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';

const kPortalPrimaryBlue = Color(0xFF1A6EBF);
const kPortalBorder = Color(0xFFE2E8F0);
const kPortalInputBorder = Color(0xFFCBD5E1);
const kPortalInputFill = Color(0xFFF8FAFC);

/// Unified spacious input decoration for all Admin and Lecturer portal forms.
InputDecoration adminInputDecoration({
  String? hintText,
  String? helperText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  Color fillColor = kPortalInputFill,
}) {
  final baseBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: kPortalInputBorder),
  );
  return InputDecoration(
    hintText: hintText,
    helperText: helperText,
    helperStyle: const TextStyle(color: AppColors.slate, fontSize: 12),
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: fillColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: baseBorder,
    enabledBorder: baseBorder,
    focusedBorder: baseBorder.copyWith(
      borderSide: const BorderSide(color: kPortalPrimaryBlue, width: 1.6),
    ),
    errorBorder: baseBorder.copyWith(
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
    focusedErrorBorder: baseBorder.copyWith(
      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.6),
    ),
  );
}

/// Option metadata for [PortalDropdownField].
class PortalDropdownOption<T> {
  const PortalDropdownOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.badge,
    this.badgeColor,
    this.badgeBgColor,
    this.leadingDotColor,
  });

  final T value;
  final String label;
  final String? subtitle;
  final String? badge;
  final Color? badgeColor;
  final Color? badgeBgColor;
  final Color? leadingDotColor;
}

/// Modern portal dropdown matching [adminInputDecoration] with a clean rounded
/// popup menu, optional status dots, badges, subtitles, and selected checkmarks.
class PortalDropdownField<T> extends StatelessWidget {
  const PortalDropdownField({
    required this.value,
    required this.options,
    required this.onChanged,
    this.label,
    this.hintText,
    this.prefixIcon,
    this.fillColor = kPortalInputFill,
    this.menuMaxHeight = 340,
    super.key,
  });

  final T? value;
  final List<PortalDropdownOption<T>> options;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hintText;
  final Widget? prefixIcon;
  final Color fillColor;
  final double menuMaxHeight;

  @override
  Widget build(BuildContext context) {
    final dropdown = DropdownButtonFormField<T>(
      key: ValueKey<T?>(value),
      initialValue: value,
      isExpanded: true,
      itemHeight: null,
      dropdownColor: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 6,
      menuMaxHeight: menuMaxHeight,
      hint: hintText != null
          ? Text(
              hintText!,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
            )
          : null,
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 20,
        color: AppColors.slate,
      ),
      style: const TextStyle(
        color: AppColors.ink,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      decoration: adminInputDecoration(
        prefixIcon: prefixIcon,
        fillColor: fillColor,
      ),
      selectedItemBuilder: (context) => options
          .map(
            (opt) => Align(
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  if (opt.leadingDotColor != null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: opt.leadingDotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      opt.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      items: options.map((opt) {
        final isSelected = opt.value == value;
        return DropdownMenuItem<T>(
          value: opt.value,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Row(
              children: [
                if (opt.leadingDotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: opt.leadingDotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isSelected
                              ? kPortalPrimaryBlue
                              : AppColors.ink,
                          fontSize: 13.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      if (opt.subtitle != null &&
                          opt.subtitle!.trim().isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          opt.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.slate,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (opt.badge != null && opt.badge!.trim().isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: opt.badgeBgColor ?? const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      opt.badge!,
                      style: TextStyle(
                        color: opt.badgeColor ?? kPortalPrimaryBlue,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: kPortalPrimaryBlue,
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );

    if (label == null || label!.trim().isEmpty) return dropdown;
    return AdminLabeledField(label: label!, child: dropdown);
  }
}

/// Top-aligned field label + child wrapper so fields never feel cramped.
class AdminLabeledField extends StatelessWidget {
  const AdminLabeledField({
    required this.label,
    required this.child,
    this.requiredField = false,
    super.key,
  });

  final String label;
  final Widget child;
  final bool requiredField;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
            children: [
              if (requiredField)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: Color(0xFFDC2626)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Clean 2-column form row with generous horizontal spacing.
class AdminModalRow extends StatelessWidget {
  const AdminModalRow({
    required this.left,
    required this.right,
    this.spacing = 16,
    super.key,
  });

  final Widget left;
  final Widget right;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        SizedBox(width: spacing),
        Expanded(child: right),
      ],
    );
  }
}

/// Subtle grouped container for optional or structured modal sections.
class AdminFormSection extends StatelessWidget {
  const AdminFormSection({
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kPortalInputFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kPortalBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: kPortalPrimaryBlue),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: AppColors.slate,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// Enterprise modal shell used across all Admin and Lecturer data-entry dialogs.
class AdminFormModal extends StatelessWidget {
  const AdminFormModal({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    required this.primaryLabel,
    required this.onSubmit,
    this.onCancel,
    this.cancelLabel = 'Cancel',
    this.footerNote,
    this.maxWidth = 620,
    this.submitting = false,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final String primaryLabel;
  final VoidCallback? onSubmit;
  final VoidCallback? onCancel;
  final String cancelLabel;
  final String? footerNote;
  final double maxWidth;
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final closeAction = onCancel ?? () => Navigator.of(context).pop(false);

    return Dialog(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: kPortalBorder),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: screenHeight * 0.90,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 22, 20, 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Icon(icon, size: 22, color: kPortalPrimaryBlue),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: AppColors.slate,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: closeAction,
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.slate,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: kPortalBorder),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 22, 28, 24),
                  child: child,
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 18),
                decoration: const BoxDecoration(
                  color: kPortalInputFill,
                  border: Border(top: BorderSide(color: kPortalBorder)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (footerNote != null) ...[
                      Expanded(
                        child: Text(
                          footerNote!,
                          style: const TextStyle(
                            color: AppColors.slate,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    OutlinedButton(
                      onPressed: submitting ? null : closeAction,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: kPortalInputBorder),
                        backgroundColor: AppColors.white,
                        minimumSize: const Size(96, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(cancelLabel),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: submitting ? null : onSubmit,
                      style: FilledButton.styleFrom(
                        backgroundColor: kPortalPrimaryBlue,
                        foregroundColor: AppColors.white,
                        minimumSize: const Size(124, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Text(primaryLabel),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows [AdminFormModal] with a crisp scale + fade entrance transition.
Future<T?> showAdminFormModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss modal',
    barrierColor: const Color(0x660F172A),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Polished, clearly scannable top-bar Sign Out button shared by Admin and Lecturer portals.
Widget portalSignOutButton({
  required VoidCallback onPressed,
  Key? key,
}) {
  return TextButton.icon(
    key: key,
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: const Color(0xFFFEF2F2),
      foregroundColor: const Color(0xFFDC2626),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      minimumSize: const Size(0, 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFFECACA)),
      ),
      textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
    ),
    icon: const Icon(Icons.logout_rounded, size: 17),
    label: const Text('Sign Out'),
  );
}

/// Clean confirmation dialog before signing out of Admin or Lecturer web portals.
Future<bool> showPortalSignOutDialog(BuildContext context) async {
  final confirmed = await showAdminFormModal<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: kPortalBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 22, 20, 18),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        size: 22,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sign Out',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'End your current portal session',
                            style: TextStyle(
                              color: AppColors.slate,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(ctx, false),
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: kPortalBorder),
              const Padding(
                padding: EdgeInsets.fromLTRB(26, 20, 26, 22),
                child: Text(
                  'Are you sure you want to sign out of the Academic Portal? You will need to sign in again to continue.',
                  style: TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(26, 14, 26, 16),
                decoration: const BoxDecoration(
                  color: kPortalInputFill,
                  border: Border(top: BorderSide(color: kPortalBorder)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        backgroundColor: AppColors.white,
                        side: const BorderSide(color: kPortalInputBorder),
                        minimumSize: const Size(96, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      key: const ValueKey('portal-confirm-sign-out'),
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: AppColors.white,
                        minimumSize: const Size(116, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Sign Out'),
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
  return confirmed == true;
}
