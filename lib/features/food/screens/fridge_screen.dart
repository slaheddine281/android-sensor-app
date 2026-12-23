import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_bottom_navigation.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../marketplace/screens/marketplace_home_screen.dart';
import '../../user/screens/account_settings_screen.dart';
import '../../user/screens/user_home_screen.dart';
import '../../user/screens/user_profile_screen.dart';
import '../models/fridge_item.dart';

class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    Widget? target;
    if (index == 0) {
      target = const UserHomeScreen();
    } else if (index == 1) {
      target = const MarketplaceHomeScreen();
    } else if (index == 2) {
      target = const UserProfileScreen();
    } else if (index == 3) {
      target = const AccountSettingsScreen();
    }
    if (target != null) {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => target!));
    }
  }

  Future<void> _showAddCustomItemDialog() async {
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ajouter un aliment'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom de l\'aliment',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Entrez un nom'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: caloriesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Calories (kcal)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Entrez un nombre positif';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      final name = nameController.text.trim();
      final calories = int.parse(caloriesController.text.trim());
      context.food.addFridgeItem(
        FridgeItem(name: name, calories: calories, quantity: 1),
      );
    }
    nameController.dispose();
    caloriesController.dispose();
  }

  List<FridgeItem> _filtered(Iterable<FridgeItem> items) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return items.toList();
    return items.where((i) => i.name.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final food = context.food;
    final selected = _filtered(food.fridgeItems);
    final available = _filtered(food.availableItems);

    return Scaffold(
      backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
      appBar: AppAppBar(
        title: 'Mon frigo',
        actions: [
          IconButton(
            onPressed: _showAddCustomItemDialog,
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Ajouter un aliment personnalisé',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Rechercher un aliment (pomme, avocat...)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: isDark ? AppColors.navyCard : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF334155)
                          : AppColors.divider,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF334155)
                          : AppColors.divider,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                children: [
                  Text(
                    '${food.fridgeItems.length} aliments · ${food.suggestions.length} repas possibles',
                    style: TextStyle(fontSize: 13, color: textSecondary),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _showAddCustomItemDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Personnalisé'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  if (selected.isNotEmpty) ...[
                    Text(
                      'Dans mon frigo',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...selected.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildItemCard(item, true, isDark),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Ajouter au frigo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (available.isEmpty)
                    const EmptyState(
                      title: 'Aucun aliment à ajouter',
                      description:
                          'Essayez une autre recherche ou ajoutez un aliment personnalisé.',
                      icon: Icons.search_off_rounded,
                    )
                  else
                    ...available.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildItemCard(item, false, isDark),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 4,
        onTap: _onBottomNavTapped,
        items: AppBottomNavigation.userNavItems,
      ),
    );
  }

  Widget _buildItemCard(FridgeItem item, bool checked, bool isDark) {
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      onTap: () => context.food.toggleFridgeItem(item),
      borderColor: checked
          ? AppColors.secondary.withValues(alpha: 0.5)
          : null,
      child: Row(
        children: [
          Checkbox(
            value: checked,
            onChanged: (_) => context.food.toggleFridgeItem(item),
            activeColor: AppColors.secondary,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                Text(
                  '${item.calories} kcal · qté ${item.quantity}',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ],
            ),
          ),
          if (checked)
            const Icon(Icons.check_circle_rounded,
                color: AppColors.secondary, size: 20),
        ],
      ),
    );
  }
}
