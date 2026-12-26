import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_use_cases.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_local_data.dart';

void main() {
  late FakeAuthRepository repository;
  late FakeLocalData local;
  setUp(() {
    repository = FakeAuthRepository();
    local = FakeLocalData();
  });
  AuthBloc build() => AuthBloc(AuthUseCases(repository, local));

  blocTest<AuthBloc, AuthState>(
    'rf01 al abrir con sesión entra directo',
    setUp: () => repository.session = true,
    build: build,
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const SignedIn()],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.1 crear la cuenta inicia la sesión',
    build: build,
    act: (bloc) =>
        bloc.add(const SignUpRequested('ana@ejemplo.com', 'una clave larga')),
    expect: () => [const SignedOut(busy: true), const SignedIn()],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.1 la contraseña corta se rechaza sin llamar al servidor',
    build: build,
    act: (bloc) => bloc.add(const SignUpRequested('ana@ejemplo.com', 'corta')),
    expect: () => [
      const SignedOut(busy: true),
      const SignedOut(failure: AuthFailure.invalidPassword),
    ],
    verify: (_) => expect(repository.session, isFalse),
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.1 el correo sin forma válida se rechaza',
    build: build,
    act: (bloc) => bloc.add(const SignUpRequested('ana@', 'una clave larga')),
    expect: () => [
      const SignedOut(busy: true),
      const SignedOut(failure: AuthFailure.invalidEmail),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.2 credenciales incorrectas muestran un solo error',
    setUp: () => repository.nextFailure = AuthFailure.invalidCredentials,
    build: build,
    act: (bloc) => bloc.add(const SignInRequested('ana@ejemplo.com', 'mala')),
    expect: () => [
      const SignedOut(busy: true),
      const SignedOut(failure: AuthFailure.invalidCredentials),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.4 si la sesión se rechaza, pide iniciar sesión',
    setUp: () => repository.session = true,
    build: build,
    act: (bloc) async {
      bloc.add(const AuthStarted());
      await pumpEventQueue();
      repository.rejected.add(null);
    },
    expect: () => [const SignedIn(), const SignedOut(expired: true)],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.5 cerrar sesión',
    build: build,
    seed: () => const SignedIn(),
    act: (bloc) => bloc.add(const SignOutRequested()),
    expect: () => [const SignedOut()],
    verify: (_) => expect(repository.signOuts, 1),
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.6 borrar la cuenta con contraseña incorrecta conserva la sesión',
    setUp: () => repository.nextFailure = AuthFailure.invalidCredentials,
    build: build,
    seed: () => const SignedIn(),
    act: (bloc) => bloc.add(const AccountDeletionRequested('mala')),
    expect: () => [
      const SignedIn(busy: true),
      const SignedIn(failure: AuthFailure.invalidCredentials),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.6 borrar la cuenta vuelve a la bienvenida',
    build: build,
    seed: () => const SignedIn(),
    act: (bloc) => bloc.add(const AccountDeletionRequested('una clave larga')),
    expect: () => [const SignedIn(busy: true), const SignedOut()],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.5 avisa antes de perder cambios sin enviar',
    setUp: () {
      repository.session = true;
      local.pending = true;
    },
    build: build,
    act: (bloc) => bloc.add(const SignOutRequested()),
    expect: () => [const SignedIn(confirmSignOut: true), const SignedIn()],
    verify: (_) {
      expect(repository.session, isTrue);
      expect(local.pending, isTrue);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.5 al confirmar, cierra y borra los datos locales',
    setUp: () {
      repository.session = true;
      local
        ..goals = true
        ..pending = true;
    },
    build: build,
    act: (bloc) => bloc.add(const SignOutRequested(confirmed: true)),
    expect: () => [const SignedOut()],
    verify: (_) {
      expect(repository.signOuts, 1);
      expect(local.goals, isFalse);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.6 borrar la cuenta borra los datos locales',
    setUp: () {
      repository.session = true;
      local.goals = true;
    },
    build: build,
    act: (bloc) => bloc.add(const AccountDeletionRequested('una clave larga')),
    verify: (_) => expect(local.goals, isFalse),
  );

  group('s11 otra cuenta en el mismo teléfono', () {
    const entrar = SignInRequested('ana@ejemplo.com', 'una clave larga');

    blocTest<AuthBloc, AuthState>(
      's11 la misma cuenta conserva sus metas',
      setUp: () => local
        ..currentOwner = 'ana'
        ..goals = true,
      build: build,
      act: (bloc) => bloc.add(entrar),
      expect: () => [const SignedOut(busy: true), const SignedIn()],
      verify: (_) => expect(local.goals, isTrue),
    );

    blocTest<AuthBloc, AuthState>(
      's11 avisa antes de borrar las de otra',
      setUp: () => local
        ..currentOwner = 'luis'
        ..goals = true,
      build: build,
      act: (bloc) => bloc.add(entrar),
      expect: () => [const SignedOut(busy: true), const OtherOwner()],
      verify: (_) => expect(local.goals, isTrue),
    );

    blocTest<AuthBloc, AuthState>(
      's11 vuelve a avisar si la app se cerró sin responder',
      setUp: () {
        repository.session = true;
        local
          ..currentOwner = 'luis'
          ..goals = true;
      },
      build: build,
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const OtherOwner()],
    );

    blocTest<AuthBloc, AuthState>(
      's11 al aceptar borra lo anterior y entra',
      setUp: () {
        repository.session = true;
        local
          ..currentOwner = 'luis'
          ..goals = true;
      },
      build: build,
      act: (bloc) => bloc.add(const PhoneTakenOver()),
      expect: () => [const SignedIn()],
      verify: (_) {
        expect(local.goals, isFalse);
        expect(local.currentOwner, 'ana');
      },
    );

    blocTest<AuthBloc, AuthState>(
      's11 al cancelar sale y no borra nada',
      setUp: () {
        repository.session = true;
        local
          ..currentOwner = 'luis'
          ..goals = true;
      },
      build: build,
      act: (bloc) => bloc.add(const EntryCancelled()),
      expect: () => [const SignedOut()],
      verify: (_) {
        expect(repository.session, isFalse);
        expect(local.goals, isTrue);
        expect(local.currentOwner, 'luis');
      },
    );

    blocTest<AuthBloc, AuthState>(
      's11 sin metas guardadas no hace falta avisar',
      setUp: () => local.currentOwner = 'luis',
      build: build,
      act: (bloc) => bloc.add(entrar),
      expect: () => [const SignedOut(busy: true), const SignedIn()],
      verify: (_) => expect(local.currentOwner, 'ana'),
    );
  });

  blocTest<AuthBloc, AuthState>(
    'rf01.8 entrar con Google inicia la sesión',
    build: build,
    act: (bloc) => bloc.add(const GoogleRequested()),
    expect: () => [
      const SignedOut(busy: true),
      const SignedIn(withGoogle: true),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    's40 cancelar en Google no muestra un error',
    setUp: () => repository.nextFailure = AuthFailure.cancelled,
    build: build,
    act: (bloc) => bloc.add(const GoogleRequested()),
    expect: () => [const SignedOut(busy: true), const SignedOut()],
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.9 pide la contraseña y después une la cuenta',
    setUp: () => repository.nextFailure = AuthFailure.linkRequired,
    build: build,
    act: (bloc) async {
      bloc.add(const GoogleRequested());
      await pumpEventQueue();
      repository.nextFailure = null;
      bloc.add(const GoogleRequested(password: 'una clave larga'));
    },
    expect: () => [
      const SignedOut(busy: true),
      const SignedOut(failure: AuthFailure.linkRequired),
      const SignedOut(busy: true),
      const SignedIn(withGoogle: true),
    ],
    verify: (_) => expect(repository.linkedWith, 'una clave larga'),
  );

  blocTest<AuthBloc, AuthState>(
    'rf01.10 cancelar la confirmación conserva la cuenta',
    setUp: () => repository
      ..session = true
      ..google = true,
    build: build,
    act: (bloc) async {
      bloc.add(const AuthStarted());
      await pumpEventQueue();
      repository.nextFailure = AuthFailure.cancelled;
      bloc.add(const AccountDeletionRequested.withGoogle());
    },
    expect: () => [
      const SignedIn(withGoogle: true),
      const SignedIn(withGoogle: true, busy: true),
      const SignedIn(withGoogle: true),
    ],
  );
}
