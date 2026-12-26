import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/photos.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_form_bloc.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_photos.dart';
import '../../support/goals.dart';

void main() {
  late FakeGoalsRepository repositorio;
  late FakePhotos fotos;

  setUp(() {
    repositorio = FakeGoalsRepository();
    fotos = FakePhotos();
  });

  GoalFormBloc crear([String? id]) => GoalFormBloc(
    GoalUseCases(repositorio, () => 'nueva', () => DateTime(2026, 12, 25, 10)),
    PhotoUseCases(fotos),
    id,
  )..add(const GoalFormStarted());

  /// La pantalla solo deja escribir cuando el formulario ya cargó.
  Future<void> Function(GoalFormBloc) alCargar(
    void Function(GoalFormBloc) act,
  ) => (bloc) async {
    await pumpEventQueue();
    act(bloc);
  };

  GoalFormEditing editando(GoalFormBloc bloc) => bloc.state as GoalFormEditing;

  void llenar(int cuantas, {Set<int> dias = everyDay}) {
    repositorio.goals.addAll([
      for (var i = 0; i < cuantas; i++)
        TrackedGoal(goalOf(id: 'm$i', days: dias), const {}),
    ]);
  }

  blocTest<GoalFormBloc, GoalFormState>(
    'rf07.1 la foto elegida se guarda con la meta',
    build: crear,
    act: (bloc) async {
      await pumpEventQueue();
      bloc
        ..add(GoalDraftChanged((d) => d.copyWith(text: 'Leer')))
        ..add(const GoalPhotoRequested(PhotoSource.camera));
      await pumpEventQueue();
      bloc.add(const GoalSubmitted());
    },
    verify: (_) {
      expect(fotos.sources, [PhotoSource.camera]);
      expect(repositorio.goals.single.goal.details.photoId, 'foto-1');
    },
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf07.1 volver sin elegir no cambia nada',
    setUp: () => fotos.picked = const Ok(null),
    build: crear,
    act: alCargar(
      (bloc) => bloc
        ..add(GoalDraftChanged((d) => d.copyWith(photoId: () => 'anterior')))
        ..add(const GoalPhotoRequested(PhotoSource.gallery)),
    ),
    verify: (bloc) => expect(editando(bloc).draft.photoId, 'anterior'),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf07.3 una foto que no se puede usar no borra lo escrito',
    setUp: () => fotos.picked = const Err(PhotoFailure.unusable),
    build: crear,
    act: alCargar(
      (bloc) => bloc
        ..add(GoalDraftChanged((d) => d.copyWith(text: 'Leer')))
        ..add(const GoalPhotoRequested(PhotoSource.gallery)),
    ),
    verify: (bloc) {
      expect(editando(bloc).failure, GoalFailure.photoUnusable);
      expect(editando(bloc).draft.text, 'Leer');
    },
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.2 una meta nueva empieza con los siete días',
    build: crear,
    verify: (bloc) {
      expect(editando(bloc).draft.days, everyDay);
      expect(editando(bloc).crowded, isFalse);
    },
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.1 sin texto no se guarda y lo dice',
    build: crear,
    act: alCargar((bloc) => bloc.add(const GoalSubmitted())),
    verify: (bloc) {
      expect(editando(bloc).failure, GoalFailure.textRequired);
      expect(repositorio.goals, isEmpty);
    },
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.1 al corregir el dato desaparece el error',
    build: crear,
    act: (bloc) async {
      await pumpEventQueue();
      bloc.add(const GoalSubmitted());
      await pumpEventQueue();
      expect(editando(bloc).failure, GoalFailure.textRequired);
      bloc.add(GoalDraftChanged((d) => d.copyWith(text: 'Leer')));
    },
    verify: (bloc) => expect(editando(bloc).failure, isNull),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03 guarda la meta nueva',
    build: crear,
    act: alCargar(
      (bloc) => bloc
        ..add(
          GoalDraftChanged((d) => d.copyWith(text: 'Leer', days: const {1, 2})),
        )
        ..add(const GoalSubmitted()),
    ),
    verify: (bloc) {
      expect(bloc.state, const GoalFormSaved());
      final goal = repositorio.goals.single.goal;
      expect(goal.details.text, 'Leer');
      expect(goal.schedules.single.days, {1, 2});
    },
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03 editar parte de lo guardado',
    setUp: () => repositorio = FakeGoalsRepository([
      TrackedGoal(goalOf(days: {1, 3}, cue: 'La cena'), const {}),
    ]),
    build: () => crear('meta-1'),
    act: (bloc) async {
      await pumpEventQueue();
      expect(editando(bloc).draft.text, 'Leer');
      expect(editando(bloc).draft.cue, 'La cena');
      expect(editando(bloc).draft.days, {1, 3});
      bloc
        ..add(GoalDraftChanged((d) => d.copyWith(text: 'Leer más')))
        ..add(const GoalSubmitted());
    },
    verify: (bloc) {
      expect(bloc.state, const GoalFormSaved());
      expect(repositorio.goals.single.goal.details.text, 'Leer más');
      expect(repositorio.goals.single.goal.schedules, hasLength(1));
    },
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03 una meta que ya no existe no se puede editar',
    build: () => crear('otra'),
    verify: (bloc) => expect(bloc.state, const GoalFormGone()),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.4 con esta, un día llega a 6: sugiere empezar con menos',
    setUp: () => llenar(5, dias: {1}),
    build: crear,
    verify: (bloc) => expect(editando(bloc).crowded, isTrue),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.4 no lo sugiere si los días elegidos tienen espacio',
    setUp: () => llenar(5, dias: {1}),
    build: crear,
    act: alCargar(
      (bloc) => bloc.add(GoalDraftChanged((d) => d.copyWith(days: const {2}))),
    ),
    verify: (bloc) => expect(editando(bloc).crowded, isFalse),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.4 pero permite guardar',
    setUp: () => llenar(6),
    build: crear,
    act: alCargar(
      (bloc) => bloc
        ..add(GoalDraftChanged((d) => d.copyWith(text: 'Una más')))
        ..add(const GoalSubmitted()),
    ),
    verify: (bloc) => expect(repositorio.goals, hasLength(7)),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03.4 al editar, la propia meta no se cuenta dos veces',
    setUp: () => llenar(5),
    build: () => crear('m0'),
    verify: (bloc) => expect(editando(bloc).crowded, isFalse),
  );

  blocTest<GoalFormBloc, GoalFormState>(
    'rf03 si no se pudo guardar conserva lo escrito',
    build: crear,
    act: alCargar((bloc) {
      repositorio.nextFailure = GoalFailure.storage;
      bloc
        ..add(GoalDraftChanged((d) => d.copyWith(text: 'Leer')))
        ..add(const GoalSubmitted());
    }),
    verify: (bloc) {
      expect(editando(bloc).failure, GoalFailure.storage);
      expect(editando(bloc).draft.text, 'Leer');
      expect(editando(bloc).saving, isFalse);
    },
  );
}
