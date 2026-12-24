import 'package:flutter/material.dart';

/// Définition d'un badge du module Exercices.
class ExerciseBadge {
  final String id;
  final String titleFr;
  final String descriptionFr;
  final IconData icon;
  final Color color;

  const ExerciseBadge({
    required this.id,
    required this.titleFr,
    required this.descriptionFr,
    required this.icon,
    required this.color,
  });
}

class ExerciseBadgeCatalog {
  ExerciseBadgeCatalog._();

  static const String firstStep = 'first_step';
  static const String ironBalance = 'iron_balance';
  static const String architect = 'architect';
  static const String sitUpPilot = 'situp_pilot';
  static const String jackStorm = 'jack_storm';
  static const String freezeMaster = 'freeze_master';
  static const String zenFlow = 'zen_flow';
  static const String beatKeeper = 'beat_keeper';
  static const String ironCore = 'iron_core';
  static const String memoryMaster = 'memory_master';
  static const String bossSlayer = 'boss_slayer';
  static const String streak3 = 'streak_3';
  static const String streak7 = 'streak_7';
  static const String ghostHunter = 'ghost_hunter';
  static const String allRounder = 'all_rounder';
  static const String completionist = 'completionist';
  static const String dailyMixHero = 'daily_mix_hero';
  static const String century = 'century';

  static const List<ExerciseBadge> all = [
    ExerciseBadge(
      id: firstStep,
      titleFr: 'Premier Pas',
      descriptionFr: 'Terminer votre première session valide',
      icon: Icons.rocket_launch_rounded,
      color: Color(0xFF3B82F6),
    ),
    ExerciseBadge(
      id: ironBalance,
      titleFr: 'Équilibre de Fer',
      descriptionFr: 'Obtenir 3 étoiles à Guardian Balance',
      icon: Icons.adjust_rounded,
      color: Color(0xFF60A5FA),
    ),
    ExerciseBadge(
      id: architect,
      titleFr: 'Architecte',
      descriptionFr: 'Obtenir 3 étoiles à Squat Tower',
      icon: Icons.apartment_rounded,
      color: Color(0xFF10B981),
    ),
    ExerciseBadge(
      id: sitUpPilot,
      titleFr: 'Pilote Fusée',
      descriptionFr: 'Obtenir 3 étoiles à Sit-up Rocket',
      icon: Icons.rocket_rounded,
      color: Color(0xFF8B5CF6),
    ),
    ExerciseBadge(
      id: jackStorm,
      titleFr: 'Tempête de Sauts',
      descriptionFr: 'Obtenir 3 étoiles à Jumping Jacks',
      icon: Icons.accessibility_new_rounded,
      color: Color(0xFF0EA5E9),
    ),
    ExerciseBadge(
      id: freezeMaster,
      titleFr: 'Maître du Gel',
      descriptionFr: 'Terminer Freeze Run sans aucune faute',
      icon: Icons.ac_unit_rounded,
      color: Color(0xFF0EA5E9),
    ),
    ExerciseBadge(
      id: zenFlow,
      titleFr: 'Maître Zen',
      descriptionFr: 'Obtenir 3 étoiles à Slow-Mo Master',
      icon: Icons.slow_motion_video_rounded,
      color: Color(0xFF06B6D4),
    ),
    ExerciseBadge(
      id: beatKeeper,
      titleFr: 'Gardien du Rythme',
      descriptionFr: 'Obtenir 3 étoiles à Rhythm Dance',
      icon: Icons.music_note_rounded,
      color: Color(0xFFEC4899),
    ),
    ExerciseBadge(
      id: ironCore,
      titleFr: 'Acier Inoxydable',
      descriptionFr: 'Obtenir 3 étoiles à Plank Statue ou Wall Sit',
      icon: Icons.shield_rounded,
      color: Color(0xFF14B8A6),
    ),
    ExerciseBadge(
      id: memoryMaster,
      titleFr: 'Mémoire d\'Éclair',
      descriptionFr: 'Obtenir 3 étoiles à Simon Says',
      icon: Icons.psychology_rounded,
      color: Color(0xFFA855F7),
    ),
    ExerciseBadge(
      id: bossSlayer,
      titleFr: 'Chasseur de Boss',
      descriptionFr: 'Vaincre le Boss dans Boss Battle',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFF59E0B),
    ),
    ExerciseBadge(
      id: streak3,
      titleFr: 'Régulier (3j)',
      descriptionFr: 'Atteindre une série de 3 jours consécutifs',
      icon: Icons.bolt_rounded,
      color: Color(0xFFF59E0B),
    ),
    ExerciseBadge(
      id: streak7,
      titleFr: 'Inarrêtable (7j)',
      descriptionFr: 'Atteindre une série de 7 jours consécutifs',
      icon: Icons.whatshot_rounded,
      color: Color(0xFFEF4444),
    ),
    ExerciseBadge(
      id: ghostHunter,
      titleFr: 'Chasseur de Fantôme',
      descriptionFr: 'Battre votre fantôme de meilleure session',
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFF8B5CF6),
    ),
    ExerciseBadge(
      id: dailyMixHero,
      titleFr: 'Héros du Mix',
      descriptionFr: 'Compléter un Daily Mix (3/3) dans la journée',
      icon: Icons.shuffle_rounded,
      color: Color(0xFF3B82F6),
    ),
    ExerciseBadge(
      id: allRounder,
      titleFr: 'Polyvalent',
      descriptionFr: 'Réussir au moins 4 exercices différents',
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFF10B981),
    ),
    ExerciseBadge(
      id: completionist,
      titleFr: 'Légende StepQuest',
      descriptionFr: 'Réussir les 11 exercices au moins une fois',
      icon: Icons.stars_rounded,
      color: Color(0xFFF59E0B),
    ),
    ExerciseBadge(
      id: century,
      titleFr: 'Centurion',
      descriptionFr: 'Cumuler 1 000 XP au total',
      icon: Icons.military_tech_rounded,
      color: Color(0xFFF59E0B),
    ),
  ];

  static ExerciseBadge? findById(String id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }
}
