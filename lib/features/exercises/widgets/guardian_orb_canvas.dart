import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../detectors/guardian_balance_detector.dart';

/// Canvas `CustomPainter` de l'orbe lumineux pour Guardian Balance.
class GuardianOrbCanvas extends StatelessWidget {
  final GuardianBalanceSnapshot snapshot;
  final double pulseValue; // 0..1

  const GuardianOrbCanvas({
    super.key,
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _GuardianOrbPainter(
          snapshot: snapshot,
          pulseValue: pulseValue,
        ),
      ),
    );
  }
}

class _GuardianOrbPainter extends CustomPainter {
  final GuardianBalanceSnapshot snapshot;
  final double pulseValue;

  _GuardianOrbPainter({
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) * 0.44;
    final safeRadius = maxRadius * 0.72;
    final perfectRadius = safeRadius * 0.42;

    final Color zoneColor;
    if (snapshot.isPenaltyActive) {
      zoneColor = AppColors.error;
    } else if (snapshot.isInPerfectZone) {
      zoneColor = AppColors.secondary;
    } else if (snapshot.isInSafeZone) {
      zoneColor = AppColors.primaryLight;
    } else {
      zoneColor = AppColors.tertiary;
    }

    // Fond radial subtil
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          zoneColor.withValues(alpha: 0.16),
          AppColors.navySurface.withValues(alpha: 0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, bgPaint);

    // Croix de repère
    final crossPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - maxRadius, center.dy),
      Offset(center.dx + maxRadius, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxRadius),
      Offset(center.dx, center.dy + maxRadius),
      crossPaint,
    );

    // Anneau extérieur (limite de dérive)
    final outerRingPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, maxRadius, outerRingPaint);

    // Anneau de la zone sûre
    final safeRingPaint = Paint()
      ..color = zoneColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawCircle(center, safeRadius, safeRingPaint);

    // Zone parfaite centrale pulsante
    final perfectFill = Paint()
      ..color = AppColors.secondary.withValues(
        alpha: snapshot.isInPerfectZone ? 0.16 + 0.08 * pulseValue : 0.06,
      )
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, perfectRadius, perfectFill);

    final perfectStroke = Paint()
      ..color = AppColors.secondary.withValues(
        alpha: snapshot.isInPerfectZone ? 0.9 : 0.4,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(center, perfectRadius, perfectStroke);

    // Position de l'orbe (avec léger tremblement visuel en cas de pénalité)
    final jitter = snapshot.isPenaltyActive
        ? math.sin(pulseValue * math.pi * 12) * 5.0
        : 0.0;
    final orbCenter = Offset(
      center.dx + snapshot.orbX * safeRadius + jitter,
      center.dy + snapshot.orbY * safeRadius,
    );

    // Ligne guide du centre vers l'orbe
    final tetherPaint = Paint()
      ..color = zoneColor.withValues(alpha: 0.35)
      ..strokeWidth = 1.8;
    canvas.drawLine(center, orbCenter, tetherPaint);

    // Halo lumineux de l'orbe
    final orbRadius = 22.0 + (snapshot.isInPerfectZone ? 3.0 * pulseValue : 0.0);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          zoneColor.withValues(alpha: 0.65),
          zoneColor.withValues(alpha: 0.15),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orbCenter, radius: orbRadius * 2.1));
    canvas.drawCircle(orbCenter, orbRadius * 2.1, haloPaint);

    // Corps de l'orbe
    final corePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        colors: [
          Colors.white,
          zoneColor,
          zoneColor.withValues(alpha: 0.85),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: orbCenter, radius: orbRadius));
    canvas.drawCircle(orbCenter, orbRadius, corePaint);

    // Anneau multiplicateur autour de l'orbe
    if (snapshot.multiplier > 1.0) {
      final multRing = Paint()
        ..color = AppColors.secondary.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawCircle(orbCenter, orbRadius + 7, multRing);
    }
  }

  @override
  bool shouldRepaint(covariant _GuardianOrbPainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.pulseValue != pulseValue;
  }
}
