import 'package:flutter/material.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/empty_state.dart';

/// Vue de repli réutilisant `EmptyState` si aucun accéléromètre n'est détecté.
class MissingSensorView extends StatelessWidget {
  final VoidCallback onBack;

  const MissingSensorView({
    super.key,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.sensors_off_rounded,
      title: 'Accéléromètre indisponible',
      description:
          'Cet appareil ne possède pas d\'accéléromètre actif (ou vous êtes sur le Web / simulateur). Teste cet exercice sur un téléphone Android réel.',
      action: AppButton(
        label: 'Retour',
        icon: Icons.arrow_back_rounded,
        onPressed: onBack,
      ),
    );
  }
}
