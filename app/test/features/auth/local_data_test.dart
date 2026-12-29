import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/photo_files.dart';
import 'package:mismetas/features/auth/data/local_data_impl.dart';
import 'package:mismetas/features/companion/data/companion_store_impl.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/goals/data/goals_repository_impl.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/settings/data/preferences_repository_impl.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

import '../../support/goals.dart';

void main() {
  test('rf01.5 borra todo lo de la cuenta y conserva el tema', () async {
    final base = AppDatabase(NativeDatabase.memory());
    addTearDown(base.close);
    final carpeta = Directory.systemTemp.createTempSync('mismetas');
    addTearDown(() => carpeta.delete(recursive: true));
    final fotos = PhotoFiles(() async => carpeta);
    final local = LocalDataImpl(base, fotos);
    final preferencias = PreferencesRepositoryImpl(base);
    var id = 0;
    final metas = GoalsRepositoryImpl(
      base,
      () => 'op-${++id}',
      () => DateTime(2026, 12, 25, 10),
    );
    expect(await local.hasGoals(), isFalse);
    expect(await local.hasPendingChanges(), isFalse);

    await local.saveOwner('ana');
    await fotos.write('foto', [1]);
    await preferencias.saveTheme(ThemeChoice.dark);
    await preferencias.saveOpening(d('2026-12-25'));
    await metas.create(goalOf());
    await metas.record(
      'meta-1',
      d('2026-12-25'),
      (_) => const DayRecord(status: CheckInStatus.done),
    );
    final ia = CompanionStoreImpl(base);
    await ia.add(const ChatMessage(ChatAuthor.person, 'Hola'));
    await ia.saveAccepted();
    await ia.saveOrder(DayOrder(d('2026-12-25'), const [DayStep('meta-1')]));
    expect(await local.owner(), 'ana');
    expect(await local.hasGoals(), isTrue);
    expect(await local.hasPendingChanges(), isTrue);

    await local.clear();
    expect(await fotos.read('foto'), isNull);
    expect(await local.owner(), isNull);
    expect(await local.hasGoals(), isFalse);
    expect(await local.hasPendingChanges(), isFalse);
    expect(await ia.messages(), isEmpty);
    expect(await ia.accepted(), isFalse);
    expect(await preferencias.lastOpening(), isNull);
    expect(await preferencias.theme(), ThemeChoice.dark);
    for (final tabla in base.allTables) {
      final filas = await base.select(tabla).get();
      expect(filas.length, tabla == base.appStates ? 1 : 0);
    }
  });
}
