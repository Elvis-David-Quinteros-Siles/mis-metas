import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_use_cases.dart';

sealed class RecoverState extends Equatable {
  const RecoverState({this.busy = false, this.failure});

  /// Se está pidiendo un código.
  final bool busy;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [busy, failure];
}

final class AskingEmail extends RecoverState {
  const AskingEmail({super.busy, super.failure});
}

final class CodeSent extends RecoverState {
  const CodeSent(this.email, {this.times = 1, super.busy, super.failure});

  final String email;

  /// Cuántos códigos se enviaron: solo sirve el último (RF-24.2).
  final int times;

  @override
  List<Object?> get props => [...super.props, email, times];
}

/// Pide el código. Cambiar la contraseña inicia una sesión, así que eso lo hace
/// `AuthBloc`.
class RecoverCubit extends Cubit<RecoverState> {
  RecoverCubit(this._auth) : super(const AskingEmail());

  final AuthUseCases _auth;

  Future<void> send(String email) async {
    emit(const AskingEmail(busy: true));
    final result = await _auth.sendCode(email);
    if (isClosed) return;
    emit(switch (result) {
      Ok() => CodeSent(email),
      Err(:final failure) => AskingEmail(failure: failure),
    });
  }

  Future<void> sendAgain() async {
    final CodeSent(:email, :times) = state as CodeSent;
    emit(CodeSent(email, times: times, busy: true));
    final result = await _auth.sendCode(email);
    // Pudo volver atrás mientras se esperaba.
    if (isClosed || state is! CodeSent) return;
    emit(switch (result) {
      Ok() => CodeSent(email, times: times + 1),
      Err(:final failure) => CodeSent(email, times: times, failure: failure),
    });
  }

  void changeEmail() => emit(const AskingEmail());
}
