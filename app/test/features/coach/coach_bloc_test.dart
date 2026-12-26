import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

import '../../support/fake_coach.dart';
import '../../support/fake_goals_repository.dart';

void main() {
  late FakeCoach ia;
  late FakeGoalsRepository metas;

  const deseo = Wish(
    text: 'Aprender inglés',
    why: ' Quiero viajar ',
    availableAt: DayPart.night,
  );

  setUp(() {
    ia = FakeCoach();
    metas = FakeGoalsRepository();
  });

  var siguiente = 0;
  CoachBloc crear() => CoachBloc(
    CoachUseCases(ia),
    GoalUseCases(metas, () => 'm${siguiente++}', () => DateTime(2026, 12, 25)),
  );

  CoachReady listo(CoachBloc bloc) => bloc.state as CoachReady;

  Future<void> pedir(CoachBloc bloc) async {
    bloc.add(const IdeasRequested(deseo));
    await pumpEventQueue();
  }

  blocTest<CoachBloc, CoachState>(
    'rf09.3 recibir propuestas no guarda nada',
    build: crear,
    act: pedir,
    verify: (bloc) {
      expect(listo(bloc).proposals, hasLength(2));
      expect(metas.goals, isEmpty);
    },
  );

  blocTest<CoachBloc, CoachState>(
    'rf09.3 «Agregar» guarda solo esa, con el porqué que escribió',
    build: crear,
    act: (bloc) async {
      await pedir(bloc);
      bloc
        ..add(const ProposalAdded(0))
        // Dos toques seguidos no la guardan dos veces.
        ..add(const ProposalAdded(0));
    },
    verify: (bloc) {
      final guardada = metas.goals.single.goal;
      expect(guardada.details.text, idiomas.text);
      expect(guardada.details.cue, idiomas.cue);
      expect(guardada.details.why, 'Quiero viajar');
      expect(guardada.schedules.single.days, idiomas.days);
      expect([for (final p in listo(bloc).proposals) p.added], [true, false]);
    },
  );

  blocTest<CoachBloc, CoachState>(
    'rf02.2 rechazar una propuesta la quita sin guardarla',
    build: crear,
    act: (bloc) async {
      await pedir(bloc);
      bloc.add(const ProposalDiscarded(0));
    },
    verify: (bloc) {
      expect(listo(bloc).proposals.single.draft.text, vocabulario.text);
      expect(metas.goals, isEmpty);
    },
  );

  blocTest<CoachBloc, CoachState>(
    'rf02.2 la que se editó y guardó en el formulario queda agregada',
    build: crear,
    act: (bloc) async {
      await pedir(bloc);
      bloc.add(const ProposalEdited(1));
    },
    verify: (bloc) {
      expect([for (final p in listo(bloc).proposals) p.added], [false, true]);
      expect(metas.goals, isEmpty);
    },
  );

  blocTest<CoachBloc, CoachState>(
    'rf09 si no se pudo guardar lo avisa y se puede repetir',
    build: crear,
    act: (bloc) async {
      await pedir(bloc);
      metas.nextFailure = GoalFailure.storage;
      bloc.add(const ProposalAdded(0));
      await pumpEventQueue();
      metas.nextFailure = null;
      bloc.add(const ProposalAdded(0));
    },
    skip: 2,
    expect: () => [
      isA<CoachReady>().having((s) => s.notSaved, 'aviso', isTrue),
      isA<CoachReady>().having((s) => s.notSaved, 'aviso', isFalse),
      isA<CoachReady>().having((s) => s.proposals[0].added, 'lista', isTrue),
    ],
  );

  blocTest<CoachBloc, CoachState>(
    'rf09.4 después de una falla se reintenta con lo mismo',
    build: crear,
    act: (bloc) async {
      ia.answer = const Err(CoachFailure.unavailable);
      await pedir(bloc);
      expect(bloc.state, const CoachFailed(CoachFailure.unavailable));
      ia.answer = const Ok(CoachProposals([idiomas]));
      bloc.add(const CoachRetried());
    },
    verify: (bloc) {
      expect(ia.wishes, [deseo, deseo]);
      expect(listo(bloc).proposals, hasLength(1));
    },
  );

  blocTest<CoachBloc, CoachState>(
    'rf10.3 mientras piensa no se gasta otra consulta',
    build: crear,
    act: (bloc) async {
      ia.gate = Completer();
      await pedir(bloc);
      bloc.add(const IdeasRequested(deseo));
      await pumpEventQueue();
      ia.gate!.complete();
    },
    verify: (_) => expect(ia.wishes, hasLength(1)),
  );

  blocTest<CoachBloc, CoachState>(
    'rf09.5 ante un deseo peligroso solo hay un mensaje de apoyo',
    build: crear,
    act: (bloc) async {
      ia.answer = const Ok(CoachSupport('Habla con alguien'));
      await pedir(bloc);
    },
    expect: () => const [CoachThinking(), CoachSupported('Habla con alguien')],
  );

  blocTest<CoachBloc, CoachState>(
    'rf10.1 mejorar da una sola versión y no guarda nada',
    build: crear,
    act: (bloc) {
      ia.answer = const Ok(CoachProposals([idiomas]));
      bloc.add(const ImprovementRequested('Inglés', ''));
    },
    verify: (bloc) {
      expect(ia.improved, ['Inglés']);
      expect(listo(bloc).proposals.single.draft, idiomas);
      expect(metas.goals, isEmpty);
    },
  );

  test('s44 usar la mejora respeta lo que la persona ya escribió', () {
    const propia = GoalDraft(text: 'Inglés', days: {2}, cue: 'Al despertar');
    final usada = CoachUseCases.apply(idiomas, propia);
    expect(usada.text, idiomas.text);
    expect(usada.cue, 'Al despertar');
    expect(usada.minimalVersion, idiomas.minimalVersion);
    // S-23: ni los días ni el momento.
    expect(usada.days, {2});
    expect(usada.dayPart, DayPart.anytime);
  });
}
