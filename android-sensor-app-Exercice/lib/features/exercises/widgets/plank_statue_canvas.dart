import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../detectors/plank_statue_detector.dart';

/// Canvas `CustomPainter` de bouclier hexagonal de gainage pour **Plank Statue**.
class PlankStatueCanvas extends StatelessWidget {
  final PlankStatueSnapshot snapshot;
  final double pulseValue;

  const PlankStatueCanvas({
    super.key,
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _PlankStatuePainter(
          snapshot: snapshot,
          pulseValue: pulseValue,
        ),
      ),
    );
  }
}

class _PlankStatuePainter extends CustomPainter {
  final PlankStatueSnapshot snapshot;
  final double pulseValue;

  _PlankStatuePainter({
    required this.snapshot,
    required this.pulseValue,
  });

  Path _hexagon(Offset center, double radius) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.44;
    final safeR = maxR * 0.74;
    final perfectR = safeR * 0.48;

    final Color zoneColor;
    if (snapshot.isPenaltyActive) {
      zoneColor = AppColors.error;
    } else if (snapshot.isInPerfectZone) {
      zoneColor = const Color(0xFF14B8A6);
    } else if (snapshot.isInSafeZone) {
      zoneColor = AppColors.primaryLight;
    } else {
      zoneColor = AppColors.tertiary;
    }

    // Aura de bouclier
    final outerHex = _hexagon(center, maxR);
    canvas.drawPath(
      outerHex,
      Paint()
        ..color = zoneColor.withValues(alpha: 0.08 + 0.04 * pulseValue)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      outerHex,
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Hexagone sûr
    final safeHex = _hexagon(center, safeR);
    canvas.drawPath(
      safeHex,
      Paint()
        ..color = zoneColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    // Cœur parfait
    final perfectHex = _hexagon(center, perfectR);
    canvas.drawPath(
      perfectHex,
      Paint()
        ..color = const Color(0xFF14B8A6)
            .withValues(alpha: snapshot.isInPerfectZone ? 0.22 : 0.06)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      perfectHex,
      Paint()
        ..color = const Color(0xFF14B8A6)
            .withValues(alpha: snapshot.isInPerfectZone ? 0.95 : 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Arc de progression de stabilité
    final pct = (snapshot.holdPercent / 100.0).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: maxR + 6),
      -math.pi / 2,
      2 * math.pi * pct,
      false,
      Paint()
        ..color = zoneColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );

    // Cristal de stabilité (bulle)
    final jitter = snapshot.isPenaltyActive
        ? math.sin(pulseValue * math.pi * 12) * 5.0
        : 0.0;
    final corePos = Offset(
      center.dx + snapshot.orbX * safeR + jitter,
      center.dy + snapshot.orbY * safeR,
    );
    final coreR = 20.0 + (snapshot.isInPerfectZone ? 2.5 * pulseValue : 0.0);

    canvas.drawPath(
      _hexagon(corePos, coreR + 8),
      Paint()
        ..color = zoneColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      _hexagon(corePos, coreR),
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, zoneColor],
        ).createShader(Rect.fromCircle(center: corePos, radius: coreR)),
    );
  }

  @override
  bool shouldRepaint(covariant _PlankStatuePainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.pulseValue != pulseValue;
  }
}
