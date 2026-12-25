import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_use_cases.dart';

sealed class AuthEvent {
  const AuthEvent();
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class SignUpRequested extends AuthEvent {
  const SignUpRequested(this.email, this.password);
  final String email;
  final String password;
}

final class SignInRequested extends AuthEvent {
  const SignInRequested(this.email, this.password);
  final String email;
  final String password;
}

final class SignOutRequested extends AuthEvent {
  const SignOutRequested({this.confirmed = false});

  /// La persona ya sabe que se pierden los cambios sin enviar.
  final bool confirmed;
}

final class AccountDeletionRequested extends AuthEvent {
  const AccountDeletionRequested(this.password);
  final String password;
}

/// Acepta borrar las metas de la otra cuenta (S-11).
final class PhoneTakenOver extends AuthEvent {
  const PhoneTakenOver();
}

/// Prefiere no entrar y conservar las metas de la otra cuenta.
final class EntryCancelled extends AuthEvent {
  const EntryCancelled();
}

final class _SessionExpired extends AuthEvent {
  const _SessionExpired();
}

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Todavía no se sabe si hay una sesión guardada.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class SignedIn extends AuthState {
  const SignedIn({
    this.busy = false,
    this.confirmSignOut = false,
    this.failure,
  });
  final bool busy;

  /// Pide confirmar: hay cambios sin enviar. Dura un solo estado.
  final bool confirmSignOut;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [busy, confirmSignOut, failure];
}

/// Hay sesión, pero el teléfono guarda metas de otra cuenta.
final class OtherOwner extends AuthState {
  const OtherOwner();
}

final class SignedOut extends AuthState {
  const SignedOut({this.busy = false, this.expired = false, this.failure});
  final bool busy;
  final bool expired;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [busy, expired, failure];
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._auth) : super(const AuthLoading()) {
    on<AuthStarted>((event, emit) async {
      emit(await _auth.hasSession() ? await _admitted() : const SignedOut());
    });
    on<SignUpRequested>(
      (event, emit) => _enter(emit, _auth.signUp(event.email, event.password)),
    );
    on<SignInRequested>(
      (event, emit) => _enter(emit, _auth.signIn(event.email, event.password)),
    );
    on<SignOutRequested>((event, emit) async {
      if (!event.confirmed && await _auth.hasPendingChanges()) {
        emit(const SignedIn(confirmSignOut: true));
        emit(const SignedIn());
        return;
      }
      await _auth.signOut();
      emit(const SignedOut());
    });
    on<PhoneTakenOver>((event, emit) async {
      await _auth.takeOverPhone();
      emit(const SignedIn());
    });
    on<EntryCancelled>((event, emit) async {
      await _auth.cancelEntry();
      emit(const SignedOut());
    });
    on<AccountDeletionRequested>((event, emit) async {
      emit(const SignedIn(busy: true));
      final result = await _auth.deleteAccount(event.password);
      // La sesión pudo ser rechazada mientras se esperaba.
      if (state is! SignedIn) return;
      emit(switch (result) {
        Ok() => const SignedOut(),
        Err(:final failure) => SignedIn(failure: failure),
      });
    });
    on<_SessionExpired>((event, emit) => emit(const SignedOut(expired: true)));
    _rejections = _auth.sessionRejected.listen(
      (_) => add(const _SessionExpired()),
    );
  }

  final AuthUseCases _auth;
  late final StreamSubscription<void> _rejections;

  Future<AuthState> _admitted() async =>
      await _auth.claimPhone() ? const SignedIn() : const OtherOwner();

  Future<void> _enter(
    Emitter<AuthState> emit,
    Future<Result<void, AuthFailure>> request,
  ) async {
    emit(const SignedOut(busy: true));
    emit(switch (await request) {
      Ok() => await _admitted(),
      Err(:final failure) => SignedOut(failure: failure),
    });
  }

  @override
  Future<void> close() async {
    await _rejections.cancel();
    return super.close();
  }
}
