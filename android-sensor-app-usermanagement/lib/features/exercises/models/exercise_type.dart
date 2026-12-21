import 'package:flutter/material.dart';

/// Identifiants des 4 jeux d'exercice du module StepQuest Exercices.
enum ExerciseType {
  guardianBalance(
    key: 'guardianBalance',
    title: 'Guardian Balance',
    subtitleFr: 'Garde l\'orbe centré en restant parfaitement stable',
    descriptionFr:
        'Tiens ton téléphone bien stable après la calibration. Plus l\'orbe reste au cœur du cercle lumineux, plus ton multiplicateur monte.',
    holdInstructionFr:
        'Tiens le téléphone fermement à deux mains (ou contre la poitrine), écran face à toi, en position portrait.',
    safetyNoticeFr:
        'Installe-toi dans un espace dégagé et arrête immédiatement en cas de vertige ou de douleur. Tiens toujours ton téléphone fermement.',
    icon: Icons.adjust_rounded,
    accentColor: Color(0xFF3B82F6),
    isImplemented: true,
    calibrationSeconds: 2,
  ),
  squatTower(
    key: 'squatTower',
    title: 'Squat Tower',
    subtitleFr: 'Chaque bon squat ajoute un étage à ta tour',
    descriptionFr:
        'Téléphone plaqué contre la poitrine : enchaîne les squats contrôlés à un rythme régulier pour débloquer des étages dorés.',
    holdInstructionFr:
        'Plaque le téléphone à plat contre ta poitrine en portrait, écran vers toi.',
    safetyNoticeFr:
        'Garde le dos droit, les genoux alignés avec les pieds, et arrête si tu ressens une douleur articulaire.',
    icon: Icons.apartment_rounded,
    accentColor: Color(0xFF10B981),
    isImplemented: false,
    calibrationSeconds: 2,
  ),
  bossBattle(
    key: 'bossBattle',
    title: 'Boss Battle',
    subtitleFr: 'Cours sur place pour infliger des combos au boss',
    descriptionFr:
        'Garde le rythme en courant sur place pour charger ton combo et faire tomber les PV du boss avant la fin du chrono.',
    holdInstructionFr:
        'Tiens le téléphone contre ta poitrine (mode course recommandé) ou dans une poche serrée.',
    safetyNoticeFr:
        'Vérifie l\'espace autour de toi avant de commencer. Pour le mode poings optionnel, garde une prise ferme (dragonne recommandée).',
    icon: Icons.local_fire_department_rounded,
    accentColor: Color(0xFFF59E0B),
    isImplemented: false,
    calibrationSeconds: 2,
  ),
  freezeRun(
    key: 'freezeRun',
    title: 'Freeze Run',
    subtitleFr: 'Bouge au vert, fige-toi instantanément au rouge',
    descriptionFr:
        'Écoute et sens les signaux : accélère sur le feu vert, prépare-toi sur l\'orange et reste immobile sur le feu rouge.',
    holdInstructionFr:
        'Tiens le téléphone fermement contre ta poitrine ou dans ta main en portrait.',
    safetyNoticeFr:
        'Garde une surface antidérapante et arrête-toi progressivement lors du signal orange.',
    icon: Icons.traffic_rounded,
    accentColor: Color(0xFFEF4444),
    isImplemented: false,
    calibrationSeconds: 2,
  );

  final String key;
  final String title;
  final String subtitleFr;
  final String descriptionFr;
  final String holdInstructionFr;
  final String safetyNoticeFr;
  final IconData icon;
  final Color accentColor;
  final bool isImplemented;
  final int calibrationSeconds;

  const ExerciseType({
    required this.key,
    required this.title,
    required this.subtitleFr,
    required this.descriptionFr,
    required this.holdInstructionFr,
    required this.safetyNoticeFr,
    required this.icon,
    required this.accentColor,
    required this.isImplemented,
    required this.calibrationSeconds,
  });

  static ExerciseType fromKey(String value) {
    for (final t in ExerciseType.values) {
      if (t.key == value) return t;
    }
    return ExerciseType.guardianBalance;
  }
}
