import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';
import 'package:mismetas/features/auth/presentation/entry_scaffold.dart';
import 'package:mismetas/features/auth/presentation/google_entry.dart';
import 'package:mismetas/features/auth/presentation/password_field.dart';

/// Formulario para crear la cuenta o iniciar sesión.
class CredentialsPage extends StatefulWidget {
  const CredentialsPage({required this.isNewAccount, super.key});

  final bool isNewAccount;

  @override
  State<CredentialsPage> createState() => _CredentialsPageState();
}

class _CredentialsPageState extends State<CredentialsPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _onEmail = FocusNode();
  final _onPassword = FocusNode();
  bool _hidden = true;

  /// Un error anterior a este formulario, o ya corregido, no se muestra.
  bool _sent = false;
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    _onEmail.addListener(_refresh);
    _onPassword.addListener(_refresh);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _onEmail.dispose();
    _onPassword.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _edited(String _) => setState(() => _sent = false);

  void _send() {
    setState(() {
      _sent = true;
      _attempts++;
    });
    context.read<AuthBloc>().add(
      widget.isNewAccount
          ? SignUpRequested(_email.text, _password.text)
          : SignInRequested(_email.text, _password.text),
    );
  }

  SolMood _mood(AuthFailure? failure) {
    if (failure != null) return SolMood.tender;
    if (_onPassword.hasFocus) {
      return _hidden ? SolMood.covering : SolMood.peeking;
    }
    return _onEmail.hasFocus ? SolMood.watching : SolMood.greeting;
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final isNew = widget.isNewAccount;
    final title = isNew ? texts.signUp : texts.signIn;
    final state = context.watch<AuthBloc>().state;
    final busy = state is SignedOut && state.busy;
    final failure = _sent && state is SignedOut ? state.failure : null;
    final message = failure == null ? null : texts.authFailure(failure);
    final onEmail =
        failure == AuthFailure.invalidEmail ||
        failure == AuthFailure.emailTaken;
    final onPassword = failure == AuthFailure.invalidPassword;
    final typed = typedOf(_password.text);

    return EntryScaffold(
      // Al crear la cuenta, Sol sube con cada carácter (RF-15.5).
      stage: isNew ? 2 + typed * 3 ~/ enoughPassword : 5,
      mood: _mood(failure),
      look: lookAt(_email.text),
      title: isNew ? texts.newAccountTitle : texts.signInTitle,
      children: [
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          focusNode: _onEmail,
          onChanged: _edited,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          decoration: InputDecoration(
            labelText: texts.email,
            errorText: onEmail ? message : null,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        PasswordField(
          controller: _password,
          focusNode: _onPassword,
          label: texts.password,
          hidden: _hidden,
          isNew: isNew,
          onToggle: () => setState(() => _hidden = !_hidden),
          onChanged: _edited,
          onSubmitted: busy ? null : _send,
          error: onPassword ? message : null,
        ),
        if (isNew)
          const SizedBox(height: 16)
        else
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () =>
                  context.push(Routes.recover, extra: _email.text.trim()),
              child: Text(texts.forgotPassword),
            ),
          ),
        if (message != null && !onEmail && !onPassword)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: EntryMessage(message),
          ),
        FilledButton(
          onPressed: busy ? null : _send,
          child: Text(busy && _sent ? texts.oneMoment : title),
        ),
        if (context.read<AuthBloc>().googleAvailable) ...[
          const SizedBox(height: 12),
          GoogleEntry(
            // Olvida su error cuando se usa el formulario.
            key: ValueKey(_attempts),
            enabled: !busy,
            onAsked: () => setState(() => _sent = false),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(isNew ? texts.haveAccount : texts.firstTime),
            TextButton(
              onPressed: () => context.pushReplacement(
                isNew ? Routes.signIn : Routes.signUp,
              ),
              child: Text(isNew ? texts.signIn : texts.signUp),
            ),
          ],
        ),
      ],
    );
  }
}
