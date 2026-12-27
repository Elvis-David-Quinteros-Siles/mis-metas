import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';

Future<void> _mostrar(
  WidgetTester tester, {
  int stage = 1,
  SolMood mood = SolMood.awake,
  bool quieto = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: quieto),
      child: SolScene(
        stage: stage,
        mood: mood,
        child: const SizedBox(height: 300, width: 360),
      ),
    ),
  ),
);

bool get _enMovimiento => SchedulerBinding.instance.hasScheduledFrame;

void main() {
  setUp(() => SolScene.livelyTime = const Duration(seconds: 30));
  tearDown(() => SolScene.livelyTime = Duration.zero);

  test('rf15.1 el paso del día sale de lo cumplido', () {
    expect(solStage(0, 0), 0);
    expect(solStage(0, 5), 0);
    expect(solStage(1, 5), 1);
    expect(solStage(4, 5), 4);
    expect(solStage(5, 5), 5);
    // La primera siempre despierta a Sol y solo todas hacen el día de sol.
    expect(solStage(1, 20), 1);
    expect(solStage(19, 20), 4);
  });

  test('rf15.1 duerme, despierta, se alegra y celebra', () {
    expect(solMood(0, 4), SolMood.asleep);
    expect(solMood(1, 4), SolMood.awake);
    expect(solMood(2, 4), SolMood.awake);
    expect(solMood(3, 4), SolMood.happy);
    expect(solMood(4, 4), SolMood.party);
  });

  test('rf15.2 ningún ánimo es triste ni enojado', () {
    for (final mood in SolMood.values) {
      expect(SolPose.of(mood).mouth.isKind, isTrue, reason: mood.name);
    }
  });

  test('s56 solo de noche es una luna, y lo que sostiene es de su ánimo', () {
    for (final mood in SolMood.values) {
      final pose = SolPose.of(mood);
      expect(pose.moon, mood == SolMood.moon ? 1 : 0, reason: mood.name);
    }
    expect(SolPose.of(SolMood.reading).prop, SolProp.book);
    expect(SolPose.of(SolMood.ringing).prop, SolProp.bell);
    expect(SolPose.of(SolMood.writing).prop, SolProp.pencil);
  });

  testWidgets('s46 Sol se mueve y a los 30 s descansa', (tester) async {
    await _mostrar(tester);
    await tester.pump(const Duration(seconds: 20));
    expect(_enMovimiento, isTrue);
    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
    expect(_enMovimiento, isFalse);

    // Un cambio lo despierta otra vez.
    await _mostrar(tester, stage: 2);
    await tester.pump(const Duration(seconds: 2));
    expect(_enMovimiento, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rf15.6 con el movimiento reducido no se anima nada', (
    tester,
  ) async {
    await _mostrar(tester, quieto: true);
    await tester.pump();
    expect(_enMovimiento, isFalse);
    await _mostrar(tester, stage: 5, mood: SolMood.party, quieto: true);
    await tester.pump();
    expect(_enMovimiento, isFalse);
  });

  for (final mood in SolMood.values) {
    testWidgets('rf15.1 dibuja a Sol en cualquier momento: ${mood.name}', (
      tester,
    ) async {
      await _mostrar(tester, stage: 5, mood: mood);
      for (var paso = 0; paso < 12; paso++) {
        await tester.pump(const Duration(milliseconds: 370));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
