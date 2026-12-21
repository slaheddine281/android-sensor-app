import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/app_button.dart';

/// Overlay de pause inspiré de `ConfirmationDialog`.
class PauseOverlay extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onQuit;

  const PauseOverlay({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onQuit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.navyCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF334155)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pause_rounded,
                  color: AppColors.primaryLight,
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Pause',
                style: AppTextStyles.titleLarge.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                'Les capteurs sont mis en veille pendant la pause.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textWhite70,
                ),
              ),
              const SizedBox(height: 22),
              AppButton(
                label: 'Reprendre',
                icon: Icons.play_arrow_rounded,
                onPressed: onResume,
              ),
              const SizedBox(height: 10),
              AppButton.secondary(
                label: 'Recommencer',
                icon: Icons.replay_rounded,
                onPressed: onRestart,
              ),
              const SizedBox(height: 10),
              AppButton.destructive(
                label: 'Quitter l\'exercice',
                icon: Icons.exit_to_app_rounded,
                onPressed: onQuit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
