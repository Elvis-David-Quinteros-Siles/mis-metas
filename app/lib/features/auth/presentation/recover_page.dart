import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';
import 'package:mismetas/features/auth/presentation/code_field.dart';
import 'package:mismetas/features/auth/presentation/entry_scaffold.dart';
import 'package:mismetas/features/auth/presentation/password_field.dart';
import 'package:mismetas/features/auth/presentation/recover_cubit.dart';

/// Recuperar la contraseña: primero el correo, después el código (RF-24).
class RecoverPage extends StatefulWidget {
  const RecoverPage({required this.email, super.key});

  /// Lo que ya se escribió al iniciar sesión.
  final String email;

  @override
  State<RecoverPage> createState() => _RecoverPageState();
}

class _RecoverPageState extends State<RecoverPage> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _onEmail = FocusNode();
  final _onCode = FocusNode();
  final _onPassword = FocusNode();
  bool _hidden = true;

  /// El último error es de cambiar la contraseña, y todavía no se corrigió.
  bool _resetting = false;

  /// El último error es de pedir el código.
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    for (final node in [_onEmail, _onCode, _onPassword]) {
      node.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final node in [_onEmail, _onCode, _onPassword]) {
      node.dispose();
    }
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _edited(String _) => setState(() => _asking = _resetting = false);

  void _ask() {
    setState(() => _asking = true);
    unawaited(context.read<RecoverCubit>().send(_email.text));
  }

  void _askAgain() {
    setState(() {
      _asking = true;
      _resetting = false;
      _code.clear();
    });
    unawaited(context.read<RecoverCubit>().sendAgain());
  }

  void _reset(String email) {
    setState(() {
      _asking = false;
      _resetting = true;
    });
    context.read<AuthBloc>().add(
      PasswordResetRequested(email, _code.text, _password.text),
    );
  }

  void _changeEmail() {
    _code.clear();
    _edited('');
    context.read<RecoverCubit>().changeEmail();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RecoverCubit>().state;
    return PopScope(
      canPop: state is AskingEmail,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _changeEmail();
      },
      child: switch (state) {
        AskingEmail() => _emailStep(state),
        CodeSent() => _codeStep(state),
      },
    );
  }

  Widget _emailStep(AskingEmail state) {
    final texts = AppLocalizations.of(context);
    final failure = _asking ? state.failure : null;
    final message = failure == null ? null : _askingFailure(texts, failure);
    final onEmail = failure == AuthFailure.invalidEmail;
    return EntryScaffold(
      stage: 3,
      mood: failure != null
          ? SolMood.tender
          : _onEmail.hasFocus
          ? SolMood.watching
          : SolMood.greeting,
      look: lookAt(_email.text),
      title: texts.recoverTitle,
      children: [
        const SizedBox(height: 4),
        _Help(texts.recoverHelp),
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          focusNode: _onEmail,
          onChanged: _edited,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          onSubmitted: state.busy ? null : (_) => _ask(),
          decoration: InputDecoration(
            labelText: texts.email,
            errorText: onEmail ? message : null,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        if (message != null && !onEmail)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: EntryMessage(message),
          ),
        FilledButton(
          onPressed: state.busy ? null : _ask,
          child: Text(state.busy ? texts.oneMoment : texts.sendCode),
        ),
      ],
    );
  }

  Widget _codeStep(CodeSent state) {
    final texts = AppLocalizations.of(context);
    final auth = context.watch<AuthBloc>().state;
    final entering = _resetting && auth is SignedOut && auth.busy;
    final busy = state.busy || entering;
    final failure = _resetting && auth is SignedOut
        ? auth.failure
        : _asking
        ? state.failure
        : null;
    final message = failure == null
        ? null
        : _resetting
        ? texts.authFailure(failure)
        : _askingFailure(texts, failure);
    final onCode = failure == AuthFailure.codeInvalid;
    final onPassword = failure == AuthFailure.invalidPassword;
    return EntryScaffold(
      stage: 4,
      mood: failure != null
          ? SolMood.tender
          : _onPassword.hasFocus
          ? (_hidden ? SolMood.covering : SolMood.peeking)
          : _onCode.hasFocus
          ? SolMood.watching
          : SolMood.greeting,
      look: Offset(_code.text.length * 2 - 6, 6),
      title: texts.codeTitle,
      onBack: _changeEmail,
      children: [
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: _Help(state.times > 1 ? texts.codeSentAgain : texts.codeSent),
        ),
        const SizedBox(height: 16),
        CodeField(
          controller: _code,
          focusNode: _onCode,
          label: texts.code,
          hasError: onCode,
          onChanged: _edited,
          onSubmitted: _onPassword.requestFocus,
        ),
        if (onCode) ...[const SizedBox(height: 8), EntryMessage(message!)],
        const SizedBox(height: 16),
        PasswordField(
          controller: _password,
          focusNode: _onPassword,
          label: texts.newPassword,
          hidden: _hidden,
          isNew: true,
          onToggle: () => setState(() => _hidden = !_hidden),
          onChanged: _edited,
          onSubmitted: busy ? null : () => _reset(state.email),
          error: onPassword ? message : null,
        ),
        const SizedBox(height: 16),
        if (message != null && !onCode && !onPassword)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: EntryMessage(message),
          ),
        FilledButton(
          onPressed: busy ? null : () => _reset(state.email),
          child: Text(entering ? texts.oneMoment : texts.changeAndEnter),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy ? null : _askAgain,
          child: Text(state.busy ? texts.oneMoment : texts.sendAnotherCode),
        ),
      ],
    );
  }

  /// Aquí el límite es de códigos por hora (RF-24.5).
  static String _askingFailure(AppLocalizations texts, AuthFailure failure) =>
      failure == AuthFailure.rateLimited
      ? texts.tooManyCodes
      : texts.authFailure(failure);
}

class _Help extends StatelessWidget {
  const _Help(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
