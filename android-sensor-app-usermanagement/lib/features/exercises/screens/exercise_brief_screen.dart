import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../detectors/guardian_balance_detector.dart';
import '../exercises_scope.dart';
import '../models/exercise_type.dart';
import 'exercise_play_screen.dart';

/// Écran de préparation : instructions, avis de sécurité, difficulté, record fantôme & muet.
class ExerciseBriefScreen extends StatefulWidget {
  final ExerciseType type;

  const ExerciseBriefScreen({
    super.key,
    required this.type,
  });

  @override
  State<ExerciseBriefScreen> createState() => _ExerciseBriefScreenState();
}

class _ExerciseBriefScreenState extends State<ExerciseBriefScreen> {
  bool _safetyAccepted = false;
  bool _loadingAck = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ack = await context.exercises.isSafetyAcknowledged(widget.type);
      if (!mounted) return;
      setState(() {
        _safetyAccepted = ack;
        _loadingAck = false;
      });
    });
  }

  Future<void> _startExercise(int difficulty) async {
    await context.exercises.acknowledgeSafety(widget.type);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExercisePlayScreen(
          type: widget.type,
          difficulty: difficulty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.exercises;
    final progress = state.progress;
    final stats = progress?.statsFor(widget.type);
    final difficulty = stats?.currentDifficulty ?? 1;
    final ghost = state.ghostFor(widget.type, difficulty);
    final config = GuardianBalanceConfig.forDifficulty(difficulty);

    return Scaffold(
      backgroundColor: context.scaffoldBgColor,
      appBar: AppAppBar(
        title: widget.type.title,
        actions: [
          IconButton(
            tooltip: state.soundEnabled ? 'Couper le son' : 'Activer le son',
            onPressed: () {
              state.setSoundEnabled(!state.soundEnabled);
            },
            icon: Icon(
              state.soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: context.textPrimaryColor,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête héro
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: widget.type.accentColor
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            widget.type.icon,
                            color: widget.type.accentColor,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.type.title,
                                style: AppTextStyles.displayMedium.copyWith(
                                  fontSize: 21,
                                  color: context.textPrimaryColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                children: [
                                  _buildPill(
                                    'Difficulté $difficulty/5',
                                    AppColors.primary,
                                  ),
                                  _buildPill(
                                    '${config.roundDurationMs ~/ 1000} s',
                                    AppColors.secondary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.type.descriptionFr,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: context.textSecondaryColor,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Position & calibration
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.phonelink_setup_rounded,
                          size: 20,
                          color: AppColors.primaryLight,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Comment tenir le téléphone',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.type.holdInstructionFr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textSecondaryColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Zone de tolérance actuelle : ±${config.safeTiltDeg.toStringAsFixed(0)}° · Calibration auto de ${widget.type.calibrationSeconds} s avant le départ.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Record fantôme
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.tertiary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.tertiary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ghost != null
                                ? 'Fantôme à battre : ${ghost.totalScore} pts'
                                : 'Aucun fantôme pour ce niveau',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: context.textPrimaryColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ghost != null
                                ? 'Votre meilleure course (niv. $difficulty) sera affichée en direct.'
                                : 'Terminez cette session pour enregistrer votre premier fantôme !',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.textSecondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Avis de sécurité
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.isDarkMode
                      ? AppColors.tertiary.withValues(alpha: 0.12)
                      : AppColors.tertiarySoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.tertiary.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.health_and_safety_outlined,
                          color: AppColors.tertiary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Avis de sécurité',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.type.safetyNoticeFr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textSecondaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!_loadingAck)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppColors.primary,
                        value: _safetyAccepted,
                        onChanged: (val) {
                          setState(() => _safetyAccepted = val ?? false);
                        },
                        title: Text(
                          'J\'ai lu et compris les consignes de sécurité.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textPrimaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              AppButton(
                label: 'Commencer l\'exercice',
                icon: Icons.play_arrow_rounded,
                onPressed: _safetyAccepted
                    ? () => _startExercise(difficulty)
                    : null,
              ),
              const SizedBox(height: 10),
              AppButton.secondary(
                label: 'Retour aux exercices',
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(color: color),
      ),
    );
  }
}
