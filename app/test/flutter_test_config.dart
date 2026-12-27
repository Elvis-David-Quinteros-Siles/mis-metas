import 'dart:async';

import 'package:mismetas/app/sol/sol_scene.dart';

/// En las pruebas, Sol descansa desde el principio: así cada imagen de
/// referencia es siempre igual y `pumpAndSettle` no espera 30 s (S-46).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SolScene.livelyTime = Duration.zero;
  await testMain();
}
