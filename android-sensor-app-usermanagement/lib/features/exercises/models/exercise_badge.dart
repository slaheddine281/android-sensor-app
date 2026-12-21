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
  static const String bossSlayer = 'boss_slayer';
  static const String freezeMaster = 'freeze_master';
  static const String streak3 = 'streak_3';
  static const String streak7 = 'streak_7';
  static const String ghostHunter = 'ghost_hunter';
  static const String allRounder = 'all_rounder';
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
      id: bossSlayer,
      titleFr: 'Chasseur de Boss',
      descriptionFr: 'Vaincre le Boss dans Boss Battle',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFF59E0B),
    ),
    ExerciseBadge(
      id: freezeMaster,
      titleFr: 'Maître du Gel',
      descriptionFr: 'Terminer Freeze Run sans aucune faute',
      icon: Icons.ac_unit_rounded,
      color: Color(0xFF0EA5E9),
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
      id: allRounder,
      titleFr: 'Polyvalent',
      descriptionFr: 'Réussir chacun des 4 exercices au moins une fois',
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFF10B981),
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
