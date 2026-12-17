import 'package:flutter/material.dart';

/// Soft ambient mesh background matching the SmartUMC Figma Splash & Login
/// frames, rendered natively with radial gradients for 60fps cold-start speed.
class LoginBackground extends StatelessWidget {
  const LoginBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        const RepaintBoundary(
          child: CustomPaint(
            painter: _AmbientMeshPainter(),
            isComplex: true,
            willChange: false,
          ),
        ),
        child,
      ],
    );
  }
}

class _AmbientMeshPainter extends CustomPainter {
  const _AmbientMeshPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFFFAFBFD));

    // Top-right cool slate-blue mist.
    _drawGlow(
      canvas,
      center: Offset(size.width * 0.88, size.height * 0.16),
      radius: size.longestSide * 0.56,
      color: const Color(0xFFCBD8E6).withValues(alpha: 0.72),
    );

    // Mid-left warm gold/cream glow.
    _drawGlow(
      canvas,
      center: Offset(size.width * 0.08, size.height * 0.50),
      radius: size.longestSide * 0.54,
      color: const Color(0xFFF2DFB4).withValues(alpha: 0.78),
    );

    // Bottom-right soft sky-blue glow.
    _drawGlow(
      canvas,
      center: Offset(size.width * 0.84, size.height * 0.86),
      radius: size.longestSide * 0.60,
      color: const Color(0xFF9AD7EC).withValues(alpha: 0.82),
    );
  }

  void _drawGlow(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color,
          color.withValues(alpha: color.a * 0.45),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientMeshPainter oldDelegate) => false;
}
