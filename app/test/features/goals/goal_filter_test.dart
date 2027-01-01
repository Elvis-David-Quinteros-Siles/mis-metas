import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_filter.dart';

import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');
  const areas = {'salud', 'casa'};
  final metas = [
    goalOf(id: '1', text: 'Practicar canción', areaId: 'casa'),
    goalOf(id: '2', text: 'Caminar', areaId: 'salud', dayPart: DayPart.night),
    goalOf(id: '3', text: 'CANTAR por la mañana', areaId: 'quitada'),
    goalOf(id: '4', text: 'Dormir', areaId: 'salud').paused(GoalPause(hoy)),
    goalOf(id: '5', text: 'Nadar').paused(GoalPause(hoy.addDays(1))),
  ];
  List<String> ids(GoalFilter filtro) => [
    for (final m in filtro.apply(metas, areas: areas, today: hoy)) m.id,
  ];

  test('rf25.4 sin filtros están todas, también en pausa', () {
    expect(ids(const GoalFilter()), ['1', '2', '3', '4', '5']);
  });

  test('rf25.4 se busca sin distinguir mayúsculas ni tildes', () {
    expect(ids(const GoalFilter(query: ' CANCION ')), ['1']);
    expect(ids(const GoalFilter(query: 'cántar')), ['3']);
    expect(ids(const GoalFilter(query: 'manana')), ['3']);
    // La tilde escrita como carácter aparte.
    expect(ids(const GoalFilter(query: 'cancio\u0301n')), ['1']);
    expect(ids(const GoalFilter(query: 'ca')), ['1', '2', '3']);
    expect(ids(const GoalFilter(query: 'c.*')), isEmpty);
  });

  test('rf25.5 los filtros se combinan', () {
    expect(ids(const GoalFilter(areaId: 'salud')), ['2', '4']);
    expect(ids(const GoalFilter(areaId: 'salud', paused: true)), ['4']);
    expect(ids(const GoalFilter(dayPart: DayPart.night)), ['2']);
    expect(ids(const GoalFilter(query: 'dor', paused: false)), isEmpty);
    // La que empieza a descansar mañana ya cuenta como pausada.
    expect(ids(const GoalFilter(paused: true)), ['4', '5']);
  });

  test('rf25.2 la de un área quitada está entre las que no tienen', () {
    expect(ids(const GoalFilter(areaId: GoalFilter.noArea)), ['3', '5']);
  });

  test('rnf17 buscar entre 200 metas tarda menos de 100 ms', () {
    final muchas = [
      for (var i = 0; i < 200; i++)
        goalOf(id: '$i', text: 'Canción número $i ${'á' * 90}'),
    ];
    const filtro = GoalFilter(query: 'cancion numero 19');
    // La mejor de varias: el equipo puede estar ocupado con otra cosa.
    final tiempos = [
      for (var i = 0; i < 10; i++)
        () {
          final reloj = Stopwatch()..start();
          expect(filtro.apply(muchas, areas: areas, today: hoy), hasLength(11));
          return reloj.elapsedMilliseconds;
        }(),
    ]..sort();
    expect(tiempos.first, lessThan(100));
  });
}
