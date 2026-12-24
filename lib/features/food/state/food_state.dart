import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/step_counter_service.dart';
import '../../../models/user_notification.dart';
import '../../../state/auth_state.dart';
import '../../../state/notification_state.dart';
import '../../../state/user_state.dart';
import '../../../state/wallet_state.dart';
import '../data/food_catalog.dart';
import '../models/fridge_item.dart';
import '../models/meal.dart';
import '../models/meal_log_entry.dart';

class FoodState extends ChangeNotifier {
  final WalletState? _wallet;
  final AuthState? _auth;
  final UserState? _users;
  final NotificationState? _notifications;
  final StepCounterService _stepCounterService;
  StreamSubscription<int>? _stepSubscription;
  int? _stepBaseline;
  String? _stepBaselineDate;

  List<FridgeItem> _fridgeItems = List<FridgeItem>.from(FoodCatalog.sampleFridge);
  final List<MealLogEntry> _loggedMeals = [];
  int _dailyGoal = 2000;
  int _steps = 0;
  bool _stepSensorAvailable = true;
  int _totalXp = 0;

  FoodState({
    WalletState? wallet,
    AuthState? auth,
    UserState? users,
    NotificationState? notifications,
    StepCounterService? stepCounterService,
  })  : _wallet = wallet,
        _auth = auth,
        _users = users,
        _notifications = notifications,
        _stepCounterService = stepCounterService ?? StepCounterService();

  List<FridgeItem> get fridgeItems => List.unmodifiable(_fridgeItems);
  List<FridgeItem> get availableItems => FoodCatalog.fridgeCatalog
      .where((item) => !_fridgeItems.any((e) => e == item))
      .toList();
  List<MealLogEntry> get loggedMeals => List.unmodifiable(_loggedMeals);
  List<Meal> get suggestions => FoodCatalog.suggestMeals(_fridgeItems);
  int get dailyGoal => _dailyGoal;
  int get steps => _steps;
  bool get stepSensorAvailable => _stepSensorAvailable;
  int get totalXp => _totalXp;
  int get level => 1 + _totalXp ~/ 500;

  int get caloriesIn =>
      _loggedMeals.fold<int>(0, (sum, entry) => sum + entry.meal.calories);
  int get caloriesBurned => (_steps * 0.04).round();
  int get netCalories => caloriesIn - caloriesBurned;
  int get remainingCalories => _dailyGoal - netCalories;

  bool isSelected(String name) =>
      _fridgeItems.any((e) => e.name.toLowerCase() == name.toLowerCase());

  void toggleFridgeItem(FridgeItem item) {
    final existing = _fridgeItems.any((e) => e == item);
    if (existing) {
      _fridgeItems.removeWhere((e) => e == item);
    } else {
      _fridgeItems.add(item);
    }
    _persist();
    notifyListeners();
  }

  void addFridgeItem(FridgeItem item) {
    if (isSelected(item.name)) return;
    _fridgeItems.add(item);
    _persist();
    notifyListeners();
  }

  void setFridgeItemQuantity(FridgeItem item, int quantity) {
    if (quantity < 1) return;
    _fridgeItems = _fridgeItems
        .map((e) => e == item ? e.copyWith(quantity: quantity) : e)
        .toList();
    _persist();
    notifyListeners();
  }

  void setFridgeItemSizePercent(FridgeItem item, int sizePercent) {
    final clamped = sizePercent.clamp(10, 300);
    _fridgeItems = _fridgeItems
        .map((e) => e == item ? e.copyWith(sizePercent: clamped) : e)
        .toList();
    _persist();
    notifyListeners();
  }

  void setDailyGoal(int goal) {
    if (goal < 500) return;
    _dailyGoal = goal;
    _persist();
    notifyListeners();
  }

  void onSteps(int totalSteps) {
    if (totalSteps < 0) return;
    _steps = totalSteps;
    notifyListeners();
  }

  void setStepSensorAvailable(bool available) {
    _stepSensorAvailable = available;
    notifyListeners();
  }

  Future<void> startStepTracking() async {
    if (!await _stepCounterService.hasStepCounter()) {
      setStepSensorAvailable(false);
      return;
    }
    if (!await _stepCounterService.hasPermission()) {
      final granted = await _stepCounterService.requestPermission();
      if (!granted) {
        setStepSensorAvailable(false);
        return;
      }
    }

    final today = DateTime.now().toIso8601String().substring(0, 10);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_kStepBaselineDate) == today) {
        _stepBaseline = prefs.getInt(_kStepBaseline);
        _stepBaselineDate = today;
      }
    } catch (_) {}

    setStepSensorAvailable(true);
    await _stepSubscription?.cancel();
    _stepSubscription = _stepCounterService.stepCount().listen(
      (total) async {
        _stepBaseline ??= total;
        _stepBaselineDate ??= today;
        if (_stepBaseline == total) {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(_kStepBaseline, total);
            await prefs.setString(_kStepBaselineDate, today);
          } catch (_) {}
        }
        onSteps((total - _stepBaseline!).clamp(0, 1000000));
      },
      onError: (_) => setStepSensorAvailable(false),
    );
  }

  static const String _kFridgeItems = 'food_fridge_items';
  static const String _kLoggedMeals = 'food_logged_meals';
  static const String _kDailyGoal = 'food_daily_goal';
  static const String _kTotalXp = 'food_total_xp';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fridgeRaw = prefs.getStringList(_kFridgeItems);
      if (fridgeRaw != null && fridgeRaw.isNotEmpty) {
        _fridgeItems = fridgeRaw
            .map((s) => FridgeItem.fromMap(
                Map<String, dynamic>.from(jsonDecode(s) as Map)))
            .toList();
      }
      final mealsRaw = prefs.getStringList(_kLoggedMeals);
      if (mealsRaw != null && mealsRaw.isNotEmpty) {
        _loggedMeals
          ..clear()
          ..addAll(mealsRaw.map((s) => MealLogEntry.fromMap(
              Map<String, dynamic>.from(jsonDecode(s) as Map))));
      }
      _dailyGoal = prefs.getInt(_kDailyGoal) ?? _dailyGoal;
      _totalXp = prefs.getInt(_kTotalXp) ?? _totalXp;
      notifyListeners();
    } catch (_) {}
  }

  void _persist() {
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(
          _kFridgeItems,
          _fridgeItems.map((i) => jsonEncode(i.toMap())).toList(),
        );
        await prefs.setStringList(
          _kLoggedMeals,
          _loggedMeals.map((e) => jsonEncode(e.toMap())).toList(),
        );
        await prefs.setInt(_kDailyGoal, _dailyGoal);
        await prefs.setInt(_kTotalXp, _totalXp);
      } catch (_) {}
    }());
  }

  static const String _kStepBaseline = 'food_step_baseline';
  static const String _kStepBaselineDate = 'food_step_baseline_date';

  @override
  void dispose() {
    _stepSubscription?.cancel();
    super.dispose();
  }

  FoodReward logMeal(Meal meal) {
    final reward = FoodCatalog.rewardFor(meal);
    _loggedMeals.add(
      MealLogEntry(
        meal: meal,
        loggedAt: DateTime.now(),
        coinsEarned: reward.coins,
        xpEarned: reward.xp,
      ),
    );
    _totalXp += reward.xp;
    _wallet?.addCoins(reward.coins);

    final user = _auth?.currentUser;
    final auth = _auth;
    final users = _users;
    if (auth != null && users != null && user != null && level > user.level) {
      auth.updateCurrentProfile(
        updatedUser: user.copyWith(level: level),
        userState: users,
        notificationState: _notifications ?? NotificationState(),
      );
    }

    _notifications?.addNotification(
      title: 'Repas enregistré : ${meal.name}',
      message: '+${reward.coins} Coins et +${reward.xp} XP gagnés.',
      type: NotificationType.marketplaceReward,
      relatedUserId: user?.id,
    );

    _persist();
    notifyListeners();
    return reward;
  }
}
