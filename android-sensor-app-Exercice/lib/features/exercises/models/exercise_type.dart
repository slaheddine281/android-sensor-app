import 'package:flutter/material.dart';

/// Identifiants des 11 jeux d'exercice du module StepQuest Exercices.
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
    metricLabelFr: 'Stabilité',
    metricUnitFr: '%',
  ),
  squatTower(
    key: 'squatTower',
    title: 'Squat Tower',
    subtitleFr: 'Chaque bon squat ajoute un étage à ta tour',
    descriptionFr:
        'Téléphone plaqué contre la poitrine : enchaîne les squats contrôlés à un rythme régulier pour construire des étages dorés (+50 % bonus).',
    holdInstructionFr:
        'Plaque le téléphone à plat contre ta poitrine en position portrait, écran vers toi, en le maintenant des deux mains.',
    safetyNoticeFr:
        'Garde le dos droit, les genoux alignés avec les pieds, et arrête immédiatement si tu ressens une douleur articulaire ou un essoufflement excessif.',
    icon: Icons.apartment_rounded,
    accentColor: Color(0xFF10B981),
    isImplemented: true,
    calibrationSeconds: 2,
    metricLabelFr: 'Étages',
    metricUnitFr: '',
  ),
  sitUpRocket(
    key: 'sitUpRocket',
    title: 'Sit-up Rocket',
    subtitleFr: 'Chaque relevé de buste propulse ta fusée',
    descriptionFr:
        'Incline le téléphone sur ta poitrine en faisant des abdos contrôlés pour faire décoller la fusée le plus haut possible.',
    holdInstructionFr:
        'Allonge-toi sur le dos, téléphone posé à plat et maintenu contre ta poitrine en portrait.',
    safetyNoticeFr:
        'Utilise un tapis de sol, ne tire jamais sur la nuque et arrête en cas de douleur lombaire.',
    icon: Icons.rocket_launch_rounded,
    accentColor: Color(0xFF8B5CF6),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Abdos',
    metricUnitFr: '',
  ),
  jumpingJacks(
    key: 'jumpingJacks',
    title: 'Jumping Jacks',
    subtitleFr: 'Enchaîne les sauts étoile en rythme',
    descriptionFr:
        'Saute en rythme en gardant le téléphone bien maintenu contre la poitrine pour charger ta jauge d\'énergie.',
    holdInstructionFr:
        'Maintiens le téléphone fermement contre ta poitrine à deux mains (ou brassard / poche serrée).',
    safetyNoticeFr:
        'Dégage l\'espace autour et au-dessus de toi, fléchis légèrement les genoux à l\'atterrissage sur une surface antidérapante.',
    icon: Icons.accessibility_new_rounded,
    accentColor: Color(0xFF0EA5E9),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Sauts',
    metricUnitFr: '',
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
    metricLabelFr: 'Fautes',
    metricUnitFr: '',
  ),
  slowMoMaster(
    key: 'slowMoMaster',
    title: 'Slow-Mo Master',
    subtitleFr: 'Récompense la fluidité, pénalise les à-coups',
    descriptionFr:
        'Réalise des mouvements continus et ultra-lents. Plus ta courbe d\'accélération est douce, plus ton score grimpe.',
    holdInstructionFr:
        'Tiens le téléphone à plat dans les deux mains devant toi.',
    safetyNoticeFr:
        'Exécute des mouvements lents et maîtrisés sans torsion brusque dans un espace dégagé.',
    icon: Icons.slow_motion_video_rounded,
    accentColor: Color(0xFF06B6D4),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Fluidité',
    metricUnitFr: '%',
  ),
  rhythmDance(
    key: 'rhythmDance',
    title: 'Rhythm Dance',
    subtitleFr: 'Bouge exactement sur le tempo',
    descriptionFr:
        'Suis les pulsations visuelles et sonores pour enchaîner les hits parfaits et faire grimper ton combo musical.',
    holdInstructionFr:
        'Tiens le téléphone fermement dans une main ou plaqué contre ta poitrine.',
    safetyNoticeFr:
        'Dégage l\'espace au sol, porte des chaussures adaptées et garde un volume raisonnable avec des écouteurs.',
    icon: Icons.music_note_rounded,
    accentColor: Color(0xFFEC4899),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Précision',
    metricUnitFr: '%',
  ),
  plankStatue(
    key: 'plankStatue',
    title: 'Plank Statue',
    subtitleFr: 'Tiens la planche immobile comme une statue',
    descriptionFr:
        'Maintiens ta position de gainage sans trembler pour remplir le bouclier de stabilité jusqu\'à la fin du chrono.',
    holdInstructionFr:
        'Pose le téléphone à plat sur le sol sous ta poitrine (ou tiens-le légèrement calé entre tes avant-bras).',
    safetyNoticeFr:
        'Garde le dos neutre sans creuser les lombaires et arrête si les tremblements deviennent douloureux.',
    icon: Icons.horizontal_rule_rounded,
    accentColor: Color(0xFF14B8A6),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Gainage',
    metricUnitFr: '%',
  ),
  wallSit(
    key: 'wallSit',
    title: 'Wall Sit',
    subtitleFr: 'La chaise contre le mur sans bouger',
    descriptionFr:
        'Garde les cuisses stables contre le mur pour accumuler un maximum d\'énergie de résistance.',
    holdInstructionFr:
        'Pose le téléphone à plat sur une cuisse, écran vers le haut, en position chaise contre le mur.',
    safetyNoticeFr:
        'Place les genoux à environ 90° au-dessus des chevilles et arrête immédiatement en cas de douleur au genou.',
    icon: Icons.chair_alt_rounded,
    accentColor: Color(0xFF6366F1),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Tenue',
    metricUnitFr: '%',
  ),
  simonSays(
    key: 'simonSays',
    title: 'Simon Says',
    subtitleFr: 'Mémorise et reproduis la séquence de mouvements',
    descriptionFr:
        'Observe la séquence affichée (Squat, Saut, Gauche, Droite, Pause) puis reproduis-la dans le bon ordre.',
    holdInstructionFr:
        'Tiens le téléphone fermement contre ta poitrine à deux mains en position portrait.',
    safetyNoticeFr:
        'Dégage l\'espace autour de toi pour effectuer chaque mouvement en toute sécurité.',
    icon: Icons.psychology_rounded,
    accentColor: Color(0xFFA855F7),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'Séquences',
    metricUnitFr: '',
  ),
  bossBattle(
    key: 'bossBattle',
    title: 'Boss Battle',
    subtitleFr: 'Cours sur place pour infliger des combos au boss',
    descriptionFr:
        'Garde le rythme en courant sur place pour charger ton combo et faire tomber les PV du boss avant la fin du chrono.',
    holdInstructionFr:
        'Maintiens le téléphone fermement contre ta poitrine (ou dans une poche serrée) et cours sur place.',
    safetyNoticeFr:
        'Vérifie l\'espace autour de toi sur une surface antidérapante. Mode course sur place uniquement (aucun coup de poing).',
    icon: Icons.local_fire_department_rounded,
    accentColor: Color(0xFFF59E0B),
    isImplemented: false,
    calibrationSeconds: 2,
    metricLabelFr: 'PV restants',
    metricUnitFr: '',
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
  final String metricLabelFr;
  final String metricUnitFr;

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
    required this.metricLabelFr,
    required this.metricUnitFr,
  });

  static List<ExerciseType> get implemented =>
      ExerciseType.values.where((t) => t.isImplemented).toList();

  static ExerciseType fromKey(String value) {
    for (final t in ExerciseType.values) {
      if (t.key == value) return t;
    }
    return ExerciseType.guardianBalance;
  }
}
