import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../detectors/squat_tower_detector.dart';

/// Canvas `CustomPainter` de la tour qui s'élève à chaque squat valide.
class SquatTowerCanvas extends StatelessWidget {
  final SquatTowerSnapshot snapshot;
  final double pulseValue;

  const SquatTowerCanvas({
    super.key,
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, double.infinity),
      painter: _SquatTowerPainter(
        snapshot: snapshot,
        pulseValue: pulseValue,
      ),
    );
  }
}

class _SquatTowerPainter extends CustomPainter {
  final SquatTowerSnapshot snapshot;
  final double pulseValue;

  _SquatTowerPainter({
    required this.snapshot,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final groundY = size.height * 0.84;
    final towerWidth = math.min(size.width * 0.56, 210.0);
    final usableHeight = size.height * 0.68;

    final maxVisibleFloors = math.max(snapshot.targetFloors, snapshot.floors + 2);
    final floorHeight =
        (usableHeight / maxVisibleFloors).clamp(14.0, 28.0);
    final gap = 3.0;

    // Sol lumineux
    final groundPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          AppColors.secondary.withValues(alpha: 0.65),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(20, groundY, size.width - 40, 3));
    canvas.drawRect(Rect.fromLTWH(20, groundY, size.width - 40, 3), groundPaint);

    // Ligne d'objectif en pointillés
    final goalY = groundY - snapshot.targetFloors * (floorHeight + gap);
    if (goalY > 18) {
      final goalPaint = Paint()
        ..color = AppColors.tertiary.withValues(alpha: 0.65)
        ..strokeWidth = 1.6;
      const dashW = 7.0;
      double x = 28;
      while (x < size.width - 28) {
        canvas.drawLine(
          Offset(x, goalY),
          Offset(math.min(x + dashW, size.width - 28), goalY),
          goalPaint,
        );
        x += dashW * 1.8;
      }

      final tp = TextPainter(
        text: TextSpan(
          text: 'Cible : ${snapshot.targetFloors} étages',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.tertiary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(28, goalY - 16));
    }

    // Étages construits (normaux en vert/bleu, bonus tempo en or)
    final visibleList = snapshot.builtFloors.length > maxVisibleFloors
        ? snapshot.builtFloors.sublist(snapshot.builtFloors.length - maxVisibleFloors)
        : snapshot.builtFloors;

    for (int i = 0; i < visibleList.length; i++) {
      final floor = visibleList[i];
      final y = groundY - (i + 1) * (floorHeight + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, y + floorHeight / 2),
          width: towerWidth * (1.0 - (i * 0.008).clamp(0.0, 0.14)),
          height: floorHeight,
        ),
        const Radius.circular(6),
      );

      final colorA = floor.isBonus ? AppColors.tertiary : AppColors.secondary;
      final colorB = floor.isBonus
          ? const Color(0xFFFDE68A)
          : AppColors.primaryLight;

      final blockPaint = Paint()
        ..shader = LinearGradient(
          colors: [colorA, colorB],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(rect.outerRect);
      canvas.drawRRect(rect, blockPaint);

      // Fenêtres minimalistes
      final winPaint = Paint()
        ..color = Colors.white.withValues(alpha: floor.isBonus ? 0.45 : 0.28);
      final winCount = 4;
      final winStep = rect.width / (winCount + 1);
      for (int w = 1; w <= winCount; w++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(rect.left + winStep * w, rect.center.dy),
              width: 8,
              height: math.max(4, floorHeight * 0.35),
            ),
            const Radius.circular(2),
          ),
          winPaint,
        );
      }
    }

    // Fantôme du prochain étage selon la phase du squat
    final nextY = groundY - (visibleList.length + 1) * (floorHeight + gap);
    if (nextY > 12) {
      final phaseColor = snapshot.isPenaltyActive
          ? AppColors.error
          : (snapshot.phase == SquatPhase.idle
              ? Colors.white.withValues(alpha: 0.16)
              : AppColors.primaryLight.withValues(alpha: 0.45 + 0.2 * pulseValue));
      final outlineRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, nextY + floorHeight / 2),
          width: towerWidth * 0.92,
          height: floorHeight,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        outlineRect,
        Paint()
          ..color = phaseColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = snapshot.phase == SquatPhase.idle ? 1.2 : 2.2,
      );
    }

    // Indicateur de jauge verticale d'accélération (à droite)
    final gaugeX = size.width - 24;
    const gaugeH = 120.0;
    final gaugeTop = size.height * 0.46 - gaugeH / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(gaugeX - 4, gaugeTop, 8, gaugeH),
        const Radius.circular(999),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    final midY = gaugeTop + gaugeH / 2;
    final norm = (snapshot.verticalAccel / 3.0).clamp(-1.0, 1.0);
    final dotY = midY - norm * (gaugeH * 0.44);
    canvas.drawCircle(
      Offset(gaugeX, dotY),
      7,
      Paint()
        ..color = snapshot.isPenaltyActive
            ? AppColors.error
            : (norm > 0.2
                ? AppColors.secondary
                : (norm < -0.2 ? AppColors.tertiary : AppColors.primaryLight)),
    );
  }

  @override
  bool shouldRepaint(covariant _SquatTowerPainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.pulseValue != pulseValue;
  }
}
