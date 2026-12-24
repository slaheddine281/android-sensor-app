import 'package:flutter/material.dart';
import 'package:stepquest/features/exercises/screens/exercises_hub_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_bottom_navigation.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../marketplace/screens/marketplace_home_screen.dart';
import 'food_home_screen.dart';
import '../../user/screens/account_settings_screen.dart';
import '../../user/screens/user_home_screen.dart';
import '../../user/screens/user_profile_screen.dart';
import '../models/fridge_item.dart';
import '../services/open_food_facts_service.dart';

class FridgeScreen extends StatefulWidget {
  final OpenFoodFactsService? apiService;

  const FridgeScreen({super.key, this.apiService});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _isLoadingOnline = false;
  String? _onlineError;
  List<FridgeItem> _onlineResults = [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchOnline() async {
    final term = _query.trim();
    if (term.isEmpty) return;
    setState(() {
      _isLoadingOnline = true;
      _onlineError = null;
    });
    try {
      final service = widget.apiService ?? OpenFoodFactsService();
      final results = await service.search(term);
      if (mounted) {
        setState(() {
          _onlineResults = results;
          if (results.isEmpty) {
            _onlineError = 'Aucun résultat en ligne pour « $term ».';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _onlineResults = [];
          _onlineError =
              'Recherche en ligne indisponible — le catalogue local reste utilisable.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingOnline = false);
      }
    }
  }

  void _onBottomNavTapped(int index) {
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
    return ListenableBuilder(
      listenable: context.food,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${food.fridgeItems.length} aliments · ${food.suggestions.length} repas possibles',
                      style: TextStyle(fontSize: 13, color: textSecondary),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _query.trim().isEmpty || _isLoadingOnline
                        ? null
                        : _searchOnline,
                    icon: const Icon(Icons.cloud_download_outlined, size: 18),
                    label: const Text('Open Food Facts'),
                  ),
                ],
              ),
            ),
            if (_isLoadingOnline)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: LinearProgressIndicator(),
              ),
            if (_onlineError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Text(
                  _onlineError!,
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  if (_onlineResults.isNotEmpty) ...[
                    Text(
                      'Résultats Open Food Facts',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._onlineResults.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildOnlineItemCard(item, isDark),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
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
        currentIndex: 5,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onTap: () => context.food.toggleFridgeItem(item),
      borderColor: checked ? AppColors.secondary.withValues(alpha: 0.4) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 10),
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                Text(
                  '${item.calories} kcal/portion | ${item.totalCalories} kcal total',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                if (checked)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _qtyChip(isDark, Icons.remove, () {
                          if (item.quantity > 1) {
                            context.food
                                .setFridgeItemQuantity(item, item.quantity - 1);
                          }
                        }),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark ? const Color(0xFF334155) : AppColors.divider,
                            ),
                          ),
                          child: Text(
                            'Qt\u00e9 : ',
                            style: TextStyle(fontSize: 12, color: textPrimary, fontWeight: FontWeight.w700),
                          ),
                        ),
                        _qtyChip(isDark, Icons.add, () {
                          context.food
                              .setFridgeItemQuantity(item, item.quantity + 1);
                        }),
                        const SizedBox(width: 4),
                        _sizeChip(item, isDark, 75),
                        _sizeChip(item, isDark, 100),
                        _sizeChip(item, isDark, 125),
                        _sizeChip(item, isDark, 0),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (checked)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Icon(Icons.check_circle_rounded,
                  color: AppColors.secondary, size: 20),
            ),
        ],
      ),
    );
  }

  Widget _qtyChip(bool isDark, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF334155) : AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16),
      ),
    );
  }

  Widget _sizeChip(FridgeItem item, bool isDark, int pct) {
    final selected = pct == 0
        ? !(item.sizePercent == 75 ||
            item.sizePercent == 100 ||
            item.sizePercent == 125)
        : item.sizePercent == pct;
    final label = pct == 0
        ? 'Perso'
        : (pct == 100 ? 'Normal' : '$pct%');
    return InkWell(
      onTap: pct == 0
          ? () => _showCustomSizeDialog(context, item)
          : () => context.food.setFridgeItemSizePercent(item, pct),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? const Color(0xFF334155) : AppColors.backgroundLight),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white : AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
  Widget _buildOnlineItemCard(FridgeItem item, bool isDark) {
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final added = context.food.isSelected(item.name);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => context.food.addFridgeItem(item),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                Text(
                  '${item.calories} kcal / 100 g',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ],
            ),
          ),
          Icon(
            added ? Icons.check_circle_rounded : Icons.add_circle_outline,
            color: added ? AppColors.secondary : AppColors.primary,
          ),
        ],
      ),
    );
  }
  void _showCustomSizeDialog(BuildContext context, FridgeItem item) {
    int selected = item.sizePercent;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Taille : ${item.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$selected % de la portion moyenne',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              Text('${item.calories} kcal/portion ? '
                  '${(item.calories * item.quantity * selected / 100).round()} kcal total',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              Slider(
                value: selected.toDouble(),
                min: 10,
                max: 300,
                divisions: 58,
                label: '$selected %',
                onChanged: (value) => setState(() => selected = value.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                context.food.setFridgeItemSizePercent(item, selected);
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Appliquer'),
            ),
          ],
        ),
      ),
    );
  }

}
