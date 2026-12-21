import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Vue de calibration (anneau de progression 2 s) + compte à rebours 3-2-1-GO.
class CountdownCalibrationOverlay extends StatelessWidget {
  final bool isCalibrating;
  final double calibrationProgress;
  final int countdownValue; // 3, 2, 1, 0 (GO)
  final String holdHint;

  const CountdownCalibrationOverlay({
    super.key,
    required this.isCalibrating,
    required this.calibrationProgress,
    required this.countdownValue,
    required this.holdHint,
  });

  @override
  Widget build(BuildContext context) {
    final isGo = !isCalibrating && countdownValue <= 0;
    final accent = isCalibrating
        ? AppColors.primaryLight
        : (isGo ? AppColors.secondary : AppColors.tertiary);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 170,
              height: 170,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 170,
                    height: 170,
                    child: CircularProgressIndicator(
                      value: isCalibrating ? calibrationProgress : 1.0,
                      strokeWidth: 8,
                      backgroundColor: const Color(0xFF1E293B),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: isCalibrating
                        ? Icon(
                            Icons.phonelink_setup_rounded,
                            key: const ValueKey('cal'),
                            size: 60,
                            color: accent,
                          )
                        : Text(
                            isGo ? 'GO !' : '$countdownValue',
                            key: ValueKey('cd_$countdownValue'),
                            style: AppTextStyles.displayLarge.copyWith(
                              fontSize: isGo ? 42 : 64,
                              color: accent,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              isCalibrating ? 'Calibration en cours...' : 'Prépare-toi !',
              style: AppTextStyles.titleLarge.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isCalibrating
                  ? 'Reste immobile quelques instants pour calibrer le capteur.\n$holdHint'
                  : 'Garde la même position pour le départ.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textWhite70,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
