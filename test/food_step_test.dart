import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/food/services/step_counter_service.dart';
import 'package:stepquest/features/food/state/food_state.dart';
import 'package:stepquest/state/auth_state.dart';
import 'package:stepquest/state/notification_state.dart';
import 'package:stepquest/state/user_state.dart';
import 'package:stepquest/state/wallet_state.dart';

TestDefaultBinaryMessenger get messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = 'com.example.stepquest/sensors_control';
  const stepChannel = 'com.example.stepquest/step_counter';

  tearDown(() {
    messenger.setMockMethodCallHandler(const MethodChannel(methodChannel), null);
    messenger.setMockStreamHandler(const EventChannel(stepChannel), null);
  });

  test('startStepTracking computes daily steps and burned kcal', () async {
    messenger.setMockMethodCallHandler(const MethodChannel(methodChannel), (call) async {
      switch (call.method) {
        case 'hasStepCounter':
          return true;
        case 'hasActivityRecognitionPermission':
          return true;
        default:
          return null;
      }
    });
    final controller = StreamController<int>();
    messenger.setMockStreamHandler(
      const EventChannel(stepChannel),
      MockStreamHandler.inline(
        onListen: (_, events) {
          controller.stream.listen(events.success);
        },
        onCancel: (_) => controller.close(),
      ),
    );

    final state = FoodState(
      wallet: WalletState(initialBalance: 0),
      auth: AuthState(),
      users: UserState(),
      notifications: NotificationState(),
      stepCounterService: StepCounterService(),
    );
    addTearDown(state.dispose);

    await state.startStepTracking();
    expect(state.stepSensorAvailable, true);
    controller.add(1200);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(state.steps, 0);
    controller.add(1500);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(state.steps, 300);
    expect(state.caloriesBurned, 12);
  });

  test('startStepTracking disables sensor when unavailable', () async {
    messenger.setMockMethodCallHandler(const MethodChannel(methodChannel), (call) async {
      if (call.method == 'hasStepCounter') return false;
      return null;
    });
    final state = FoodState();
    addTearDown(state.dispose);
    await state.startStepTracking();
    expect(state.stepSensorAvailable, false);
    expect(state.steps, 0);
  });
}
