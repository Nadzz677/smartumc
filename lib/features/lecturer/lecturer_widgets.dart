import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';

const kLecturerPrimaryBlue = Color(0xFF1A6EBF);
const kLecturerPrimaryBlueDark = Color(0xFF155A9E);
const kLecturerBorder = Color(0xFFE2E8F0);
const kLecturerSurfaceBg = Color(0xFFF5F7FA);

const kLecturerGreen = Color(0xFF16A34A);
const kLecturerGreenBg = Color(0xFFECFDF5);
const kLecturerGreenBorder = Color(0xFFBBF7D0);

const kLecturerYellow = Color(0xFFD97706);
const kLecturerYellowBg = Color(0xFFFFFBEB);
const kLecturerYellowBorder = Color(0xFFFDE68A);

const kLecturerRed = Color(0xFFDC2626);
const kLecturerRedBg = Color(0xFFFEF2F2);
const kLecturerRedBorder = Color(0xFFFECACA);

ButtonStyle lecturerPrimaryButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: kLecturerPrimaryBlue,
    foregroundColor: AppColors.white,
    disabledBackgroundColor: const Color(0xFFCBD5E1),
    disabledForegroundColor: AppColors.white,
    minimumSize: const Size(0, 42),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

ButtonStyle lecturerOutlinedButtonStyle() {
  return OutlinedButton.styleFrom(
    foregroundColor: AppColors.ink,
    side: const BorderSide(color: kLecturerBorder),
    minimumSize: const Size(0, 42),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

Widget lecturerCard({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  Color color = AppColors.white,
  Color borderColor = kLecturerBorder,
  double radius = 14,
}) {
  return Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

String lecturerInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'L';
  final first = parts.first.replaceAll('.', '');
  if (parts.length == 1) {
    return first.isEmpty ? 'L' : first[0].toUpperCase();
  }
  final second = parts[1].replaceAll('.', '');
  final a = first.isEmpty ? '' : first[0].toUpperCase();
  final b = second.isEmpty ? '' : second[0].toUpperCase();
  return '$a$b'.isEmpty ? 'L' : '$a$b';
}

Widget lecturerStatusPill(String status) {
  final normalized = status.toLowerCase();
  final (bg, fg, label, showDot) = switch (normalized) {
    'open' || 'active' || 'live' => (
      kLecturerGreenBg,
      const Color(0xFF15803D),
      'Live',
      true,
    ),
    'closed' || 'completed' => (
      const Color(0xFFF1F5F9),
      const Color(0xFF475569),
      'Completed',
      false,
    ),
    _ => (
      const Color(0xFFEFF6FF),
      kLecturerPrimaryBlue,
      'Draft',
      false,
    ),
  };

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class LecturerAttendanceRing extends StatelessWidget {
  const LecturerAttendanceRing({
    required this.percentage,
    required this.color,
    required this.trackColor,
    this.size = 46,
    super.key,
  });

  final int percentage;
  final Color color;
  final Color trackColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final clamped = percentage.clamp(0, 100);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: clamped / 100.0,
              color: color,
              trackColor: trackColor,
            ),
          ),
          Text(
            '$clamped%',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 4.5;
    final rect = Offset.zero & size;
    final inset = rect.deflate(strokeWidth / 2);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawOval(inset, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        inset,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Static preview frame for the attendance QR code before Stage 4C connects
/// `getAttendanceQr` and the approved `qr_flutter` renderer.
class LecturerQrPreviewFrame extends StatelessWidget {
  const LecturerQrPreviewFrame({
    required this.size,
    this.isActive = false,
    super.key,
  });

  final double size;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? const Color(0xFFBFDBFE) : kLecturerBorder,
          width: 1.5,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size * 0.84, size * 0.84),
            painter: _QrPlaceholderPainter(
              color: isActive
                  ? const Color(0xFF0F172A).withValues(alpha: 0.16)
                  : const Color(0xFF94A3B8).withValues(alpha: 0.22),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kLecturerBorder),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.qr_code_2_rounded,
                  size: size >= 240 ? 32 : 24,
                  color: isActive ? kLecturerPrimaryBlue : AppColors.slate,
                ),
                const SizedBox(height: 4),
                Text(
                  'Stage 4C Preview',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: size >= 240 ? 12 : 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Live QR connects next',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.slate,
                    fontSize: size >= 240 ? 10 : 9,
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

class _QrPlaceholderPainter extends CustomPainter {
  const _QrPlaceholderPainter({required this.color});

  final Color color;

  void _drawFinder(Canvas canvas, double x, double y, double cell, Paint p) {
    canvas.drawRect(Rect.fromLTWH(x, y, cell * 7, cell), p);
    canvas.drawRect(Rect.fromLTWH(x, y + cell * 6, cell * 7, cell), p);
    canvas.drawRect(Rect.fromLTWH(x, y, cell, cell * 7), p);
    canvas.drawRect(Rect.fromLTWH(x + cell * 6, y, cell, cell * 7), p);
    canvas.drawRect(
      Rect.fromLTWH(x + cell * 2, y + cell * 2, cell * 3, cell * 3),
      p,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final p = Paint()..color = color;

    _drawFinder(canvas, 0, 0, cell, p);
    _drawFinder(canvas, (grid - 7) * cell, 0, cell, p);
    _drawFinder(canvas, 0, (grid - 7) * cell, cell, p);

    for (var row = 0; row < grid; row++) {
      for (var col = 0; col < grid; col++) {
        final inTopLeft = row < 8 && col < 8;
        final inTopRight = row < 8 && col >= grid - 8;
        final inBottomLeft = row >= grid - 8 && col < 8;
        if (inTopLeft || inTopRight || inBottomLeft) continue;
        final hash = (row * 17 + col * 31 + row * col) % 7;
        if (hash == 0 || hash == 2 || hash == 5) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell * 0.92, cell * 0.92),
            p,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPlaceholderPainter oldDelegate) =>
      oldDelegate.color != color;
}
