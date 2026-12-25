import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_use_cases.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';

import '../../support/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository());
  AuthBloc build() => AuthBloc(AuthUseCases(repository));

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
}
