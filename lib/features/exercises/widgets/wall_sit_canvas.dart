import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../detectors/wall_sit_detector.dart';

/// Canvas `CustomPainter` de jauge d'endurance murale pour **Wall Sit**.
class WallSitCanvas extends StatelessWidget {
  final WallSitSnapshot snapshot;
  final double pulseValue;

  const WallSitCanvas({
    super.key,
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _WallSitPainter(
          snapshot: snapshot,
          pulseValue: pulseValue,
        ),
      ),
    );
  }
}

class _WallSitPainter extends CustomPainter {
  final WallSitSnapshot snapshot;
  final double pulseValue;

  _WallSitPainter({
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.42;

    final Color zoneColor;
    if (snapshot.isPenaltyActive) {
      zoneColor = AppColors.error;
    } else if (snapshot.isInPerfectZone) {
      zoneColor = const Color(0xFF6366F1);
    } else if (snapshot.isInSafeZone) {
      zoneColor = AppColors.primaryLight;
    } else {
      zoneColor = AppColors.tertiary;
    }

    // Fond de la cuve énergétique
    final clipCircle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.save();
    canvas.clipPath(clipCircle);

    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0F172A));

    // Liquide d'endurance montant selon `chargeRatio`
    final liquidTop =
        (center.dy + radius) - (radius * 2 * snapshot.chargeRatio.clamp(0.0, 1.0));
    final wavePath = Path()..moveTo(center.dx - radius, center.dy + radius);
    for (double dx = -radius; dx <= radius; dx += 8) {
      final wave = math.sin((dx / 24.0) + pulseValue * math.pi * 2) *
          (snapshot.isInSafeZone ? 4.0 : 9.0);
      wavePath.lineTo(center.dx + dx, liquidTop + wave);
    }
    wavePath
      ..lineTo(center.dx + radius, center.dy + radius)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            zoneColor.withValues(alpha: 0.72),
            zoneColor.withValues(alpha: 0.30),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    canvas.restore();

    // Cercle de contour + repère de niveau
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Anneau de progression 90°/endurance
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + 7),
      -math.pi / 2,
      2 * math.pi * snapshot.chargeRatio.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = zoneColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round,
    );

    // Bulle d'équilibre cuisse (carré arrondi style niveaux)
    final safeR = radius * 0.62;
    canvas.drawCircle(
      center,
      safeR * 0.48,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final jitter = snapshot.isPenaltyActive
        ? math.sin(pulseValue * math.pi * 12) * 5.0
        : 0.0;
    final bubblePos = Offset(
      center.dx + snapshot.driftX * safeR + jitter,
      center.dy + snapshot.driftY * safeR,
    );
    canvas.drawCircle(
      bubblePos,
      16,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, zoneColor],
        ).createShader(Rect.fromCircle(center: bubblePos, radius: 16)),
    );

    // Texte % tenu au bas
    final tp = TextPainter(
      text: TextSpan(
        text: '${snapshot.holdPercent.round()}%',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy + radius - 34));
  }

  @override
  bool shouldRepaint(covariant _WallSitPainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.pulseValue != pulseValue;
  }
}
