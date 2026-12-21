import 'package:flutter/material.dart';
import 'state/exercises_state.dart';

/// Fournit [ExercisesState] à l'arbre de widgets sans modifier `AppStateProvider`.
class ExercisesScope extends InheritedWidget {
  final ExercisesState exercisesState;

  const ExercisesScope({
    super.key,
    required this.exercisesState,
    required super.child,
  });

  static ExercisesState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ExercisesScope>();
    assert(scope != null, 'No ExercisesScope found in context');
    return scope!.exercisesState;
  }

  @override
  bool updateShouldNotify(covariant ExercisesScope oldWidget) =>
      oldWidget.exercisesState != exercisesState;
}

extension ExercisesContextExtension on BuildContext {
  ExercisesState get exercises => ExercisesScope.of(this);
}
