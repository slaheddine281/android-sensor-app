import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../detectors/sit_up_rocket_detector.dart';

/// Canvas `CustomPainter` de la fusée qui décolle à chaque relevé de buste.
class SitUpRocketCanvas extends StatelessWidget {
  final SitUpRocketSnapshot snapshot;
  final double pulseValue;

  const SitUpRocketCanvas({
    super.key,
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, double.infinity),
      painter: _SitUpRocketPainter(
        snapshot: snapshot,
        pulseValue: pulseValue,
      ),
    );
  }
}

class _SitUpRocketPainter extends CustomPainter {
  final SitUpRocketSnapshot snapshot;
  final double pulseValue;

  _SitUpRocketPainter({
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final launchY = size.height * 0.80;
    final orbitY = size.height * 0.16;
    final flightSpan = launchY - orbitY;

    // Étoiles de fond légères
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.35);
    const starPositions = [
      Offset(0.14, 0.18),
      Offset(0.82, 0.14),
      Offset(0.24, 0.34),
      Offset(0.76, 0.30),
      Offset(0.10, 0.52),
      Offset(0.88, 0.48),
      Offset(0.32, 0.62),
      Offset(0.72, 0.68),
      Offset(0.18, 0.74),
      Offset(0.84, 0.78),
    ];
    for (int i = 0; i < starPositions.length; i++) {
      final p = starPositions[i];
      final dy = ((p.dy + snapshot.altitudeRatio * 0.08 * (i.isEven ? 1 : 0.5)) % 1.0);
      canvas.drawCircle(
        Offset(p.dx * size.width, dy * size.height),
        i.isEven ? 1.8 : 1.2,
        starPaint,
      );
    }

    // Ligne d'orbite cible
    final orbitPaint = Paint()
      ..color = AppColors.tertiary.withValues(alpha: 0.7)
      ..strokeWidth = 1.6;
    double x = 28;
    while (x < size.width - 28) {
      canvas.drawLine(
        Offset(x, orbitY),
        Offset(math.min(x + 8, size.width - 28), orbitY),
        orbitPaint,
      );
      x += 14;
    }
    final tp = TextPainter(
      text: TextSpan(
        text: 'Orbite cible : ${snapshot.targetReps} abdos',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.tertiary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(28, orbitY - 17));

    // Rampe de lancement
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, launchY + 26),
          width: 110,
          height: 8,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF334155),
    );

    // Position verticale de la fusée
    final clampedAlt = snapshot.altitudeRatio.clamp(0.0, 1.08);
    final jitter = snapshot.isPenaltyActive
        ? math.sin(pulseValue * math.pi * 12) * 5.0
        : 0.0;
    final rocketY = launchY - clampedAlt * flightSpan;
    final rocketCenter = Offset(centerX + jitter, rocketY);

    // Traînée lumineuse sous la fusée
    if (clampedAlt > 0.02) {
      canvas.drawLine(
        Offset(centerX, launchY + 20),
        Offset(rocketCenter.dx, rocketCenter.dy + 28),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.transparent,
              const Color(0xFF8B5CF6).withValues(alpha: 0.45),
            ],
          ).createShader(Rect.fromPoints(
            Offset(centerX, launchY + 20),
            Offset(rocketCenter.dx, rocketCenter.dy + 28),
          ))
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }

    // Flamme du réacteur proportionnelle à l'inclinaison live
    final flameStrength = snapshot.boostFlashActive
        ? 1.0
        : math.max(0.18, snapshot.liveFlame);
    final flameLen = 22.0 + 46.0 * flameStrength + 8.0 * pulseValue;
    final flamePath = Path()
      ..moveTo(rocketCenter.dx - 13, rocketCenter.dy + 24)
      ..quadraticBezierTo(
        rocketCenter.dx,
        rocketCenter.dy + 24 + flameLen,
        rocketCenter.dx + 13,
        rocketCenter.dy + 24,
      )
      ..close();
    canvas.drawPath(
      flamePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: snapshot.isPenaltyActive
              ? [AppColors.error, Colors.transparent]
              : (snapshot.boostFlashActive
                  ? [Colors.white, AppColors.tertiary, AppColors.error]
                  : [AppColors.tertiary, const Color(0xFFF97316)]),
        ).createShader(Rect.fromLTWH(
          rocketCenter.dx - 16,
          rocketCenter.dy + 22,
          32,
          flameLen + 6,
        )),
    );

    // Ailerons de la fusée
    final finColor = snapshot.isPenaltyActive
        ? AppColors.error
        : const Color(0xFF8B5CF6);
    final leftFin = Path()
      ..moveTo(rocketCenter.dx - 18, rocketCenter.dy + 4)
      ..lineTo(rocketCenter.dx - 32, rocketCenter.dy + 26)
      ..lineTo(rocketCenter.dx - 14, rocketCenter.dy + 22)
      ..close();
    final rightFin = Path()
      ..moveTo(rocketCenter.dx + 18, rocketCenter.dy + 4)
      ..lineTo(rocketCenter.dx + 32, rocketCenter.dy + 26)
      ..lineTo(rocketCenter.dx + 14, rocketCenter.dy + 22)
      ..close();
    canvas.drawPath(leftFin, Paint()..color = finColor);
    canvas.drawPath(rightFin, Paint()..color = finColor);

    // Corps principal de la fusée
    final bodyPath = Path()
      ..moveTo(rocketCenter.dx, rocketCenter.dy - 42)
      ..quadraticBezierTo(
        rocketCenter.dx + 22,
        rocketCenter.dy - 14,
        rocketCenter.dx + 18,
        rocketCenter.dy + 24,
      )
      ..lineTo(rocketCenter.dx - 18, rocketCenter.dy + 24)
      ..quadraticBezierTo(
        rocketCenter.dx - 22,
        rocketCenter.dy - 14,
        rocketCenter.dx,
        rocketCenter.dy - 42,
      )
      ..close();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Colors.white, Color(0xFFCBD5E1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCenter(
          center: rocketCenter,
          width: 44,
          height: 68,
        )),
    );

    // Hublot lumineux
    canvas.drawCircle(
      Offset(rocketCenter.dx, rocketCenter.dy - 6),
      9,
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawCircle(
      Offset(rocketCenter.dx, rocketCenter.dy - 6),
      6.5,
      Paint()
        ..color = snapshot.boostFlashActive
            ? AppColors.secondary
            : AppColors.primaryLight,
    );

    // Jauge d'inclinaison live à droite
    final gaugeX = size.width - 24;
    const gaugeH = 120.0;
    final gaugeTop = size.height * 0.48 - gaugeH / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(gaugeX - 4, gaugeTop, 8, gaugeH),
        const Radius.circular(999),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    final fillH = gaugeH * snapshot.liveFlame.clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(gaugeX - 4, gaugeTop + gaugeH - fillH, 8, fillH),
        const Radius.circular(999),
      ),
      Paint()
        ..color = snapshot.phase == SitUpPhase.rising
            ? AppColors.secondary
            : const Color(0xFF8B5CF6),
    );
  }

  @override
  bool shouldRepaint(covariant _SitUpRocketPainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.pulseValue != pulseValue;
  }
}
