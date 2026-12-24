import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../marketplace/screens/marketplace_home_screen.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_bottom_navigation.dart';
import '../../food/screens/food_home_screen.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/loading_view.dart';
import '../../../widgets/metric_card.dart';
import '../../user/screens/account_settings_screen.dart';
import '../../user/screens/user_home_screen.dart';
import '../../user/screens/user_profile_screen.dart';
import '../exercises_scope.dart';
import '../gamification/gamification_engine.dart';
import '../models/exercise_badge.dart';
import '../models/exercise_progress.dart';
import '../models/exercise_type.dart';
import '../widgets/daily_mix_card.dart';
import '../widgets/exercise_card.dart';
import 'badges_history_screen.dart';
import 'exercise_brief_screen.dart';

/// Onglet principal `Exercices` (XP, niveau, série, badges et les 4 jeux).
class ExercisesHubScreen extends StatefulWidget {
  const ExercisesHubScreen({super.key});

  @override
  State<ExercisesHubScreen> createState() => _ExercisesHubScreenState();
}

class _ExercisesHubScreenState extends State<ExercisesHubScreen> {
  static const int _navIndex = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.auth.currentUser ??
          (context.users.allUsers.isNotEmpty
              ? context.users.allUsers.first
              : null);
      if (user != null) {
        context.exercises.ensureLoadedForUser(
          user.id,
          floorLevel: user.level,
        );
      }
    });
  }

  void _onBottomNavTapped(int index) {
    if (index == _navIndex) return;
    Widget? target;
    if (index == 0) {
      target = const UserHomeScreen();
    } else if (index == 1) {
      target = const ExercisesHubScreen();
    } else if (index == 2) {
      target = const MarketplaceHomeScreen();
    } else if (index == 3) {
      target = const UserProfileScreen();
    } else if (index == 4) {
      target = const AccountSettingsScreen();
    } else if (index == 5) {
      target = const FoodHomeScreen();
    }
    if (target != null) {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => target!));
    }
  }
  @override
  Widget build(BuildContext context) {
    final user = context.auth.currentUser ??
        (context.users.allUsers.isNotEmpty
            ? context.users.allUsers.first
            : null);
    final exercisesState = context.exercises;

    return Scaffold(
      backgroundColor: context.scaffoldBgColor,
      appBar: AppAppBar(
        title: 'Exercices',
        showBackButton: false,
        actions: [
          IconButton(
            tooltip: 'Badges et historique',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const BadgesHistoryScreen(),
                ),
              );
            },
            icon: Icon(
              Icons.emoji_events_outlined,
              color: context.textPrimaryColor,
            ),
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Veuillez vous connecter.'))
          : ListenableBuilder(
              listenable: exercisesState,
              builder: (context, _) {
                if (exercisesState.isLoading && exercisesState.progress == null) {
                  return const LoadingView(
                    message: 'Chargement de votre progression...',
                  );
                }

                final progress = exercisesState.progress ??
                    ExerciseProgress.empty(user.id, initialLevel: user.level);
                final xpFraction = GamificationEngine.levelProgressFraction(
                  progress.totalXp,
                  progress.level,
                );
                final nextLevelXp =
                    GamificationEngine.xpRequiredForLevel(progress.level + 1);
                final dailyMix = exercisesState.dailyMixForDate();
                final implementedCount = ExerciseType.implemented.length;

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => exercisesState.refreshFromCloud(
                    floorLevel: user.level,
                  ),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Carte XP & Niveau
                        AppCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Niveau ${progress.level}',
                                        style: AppTextStyles.titleLarge.copyWith(
                                          color: context.textPrimaryColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${progress.totalXp} XP / $nextLevelXp XP',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: context.textSecondaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: context.isDarkMode
                                          ? const Color(0xFF1E3A8A)
                                              .withValues(alpha: 0.4)
                                          : AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.bolt_rounded,
                                          size: 16,
                                          color: AppColors.primaryLight,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          exercisesState.pendingSyncCount > 0
                                              ? '${exercisesState.pendingSyncCount} hors-ligne'
                                              : 'Synchronisé',
                                          style:
                                              AppTextStyles.labelSmall.copyWith(
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: xpFraction,
                                  minHeight: 8,
                                  backgroundColor: context.borderColor,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // KPIs Série & Badges
                        Row(
                          children: [
                            Expanded(
                              child: MetricCard(
                                label: 'Série actuelle',
                                value: '${progress.currentStreak}',
                                subtitle: 'j',
                                valueColor: AppColors.tertiary,
                                icon: Icons.local_fire_department_rounded,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const BadgesHistoryScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: MetricCard(
                                label: 'Badges',
                                value: '${progress.unlockedBadgeIds.length}',
                                subtitle:
                                    '/ ${ExerciseBadgeCatalog.all.length}',
                                valueColor: AppColors.secondary,
                                icon: Icons.emoji_events_rounded,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const BadgesHistoryScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        DailyMixCard(
                          status: dailyMix,
                          implementedCount: implementedCount,
                          onPickTap: (picked) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ExerciseBriefScreen(type: picked),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 22),

                        Text(
                          'Défis accéléromètre',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Détection par capteur matériel et course contre votre fantôme.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondaryColor,
                          ),
                        ),
                        const SizedBox(height: 14),

                        for (final type in ExerciseType.values) ...[
                          ExerciseCard(
                            type: type,
                            stats: progress.statsFor(type),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ExerciseBriefScreen(type: type),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _navIndex,
        onTap: _onBottomNavTapped,
        items: AppBottomNavigation.userNavItems,
      ),
    );
  }
}
