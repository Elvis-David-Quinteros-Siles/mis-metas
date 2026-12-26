import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/settings/data/preferences_repository_impl.dart';

import '../../support/goals.dart';

void main() {
  test('rf11.1 recuerda la última apertura en este teléfono', () async {
    final base = AppDatabase(NativeDatabase.memory());
    addTearDown(base.close);
    final preferencias = PreferencesRepositoryImpl(base);
    expect(await preferencias.lastOpening(), isNull);
    await preferencias.saveOpening(d('2026-12-20'));
    await preferencias.saveOpening(d('2026-12-25'));
    expect(await preferencias.lastOpening(), d('2026-12-25'));
  });

  test('rf02.1 recuerda que la guía ya se mostró', () async {
    final base = AppDatabase(NativeDatabase.memory());
    addTearDown(base.close);
    final preferencias = PreferencesRepositoryImpl(base);
    expect(await preferencias.guideShown(), isFalse);
    await preferencias.saveGuideShown();
    expect(await preferencias.guideShown(), isTrue);
  });
}
