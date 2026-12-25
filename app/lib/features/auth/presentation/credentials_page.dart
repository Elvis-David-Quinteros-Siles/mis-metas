import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';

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
  bool _hidden = true;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _send() {
    setState(() => _sent = true);
    context.read<AuthBloc>().add(
      widget.isNewAccount
          ? SignUpRequested(_email.text, _password.text)
          : SignInRequested(_email.text, _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = widget.isNewAccount ? texts.signUp : texts.signIn;
    final state = context.watch<AuthBloc>().state;
    final busy = state is SignedOut && state.busy;
    // Un error anterior a este formulario no se muestra.
    final failure = _sent && state is SignedOut ? state.failure : null;
    final message = failure == null ? null : texts.authFailure(failure);
    final onEmail =
        failure == AuthFailure.invalidEmail ||
        failure == AuthFailure.emailTaken;
    final onPassword = failure == AuthFailure.invalidPassword;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            children: [
              TextField(
                controller: _email,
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
              TextField(
                controller: _password,
                obscureText: _hidden,
                textInputAction: TextInputAction.done,
                autofillHints: [
                  if (widget.isNewAccount)
                    AutofillHints.newPassword
                  else
                    AutofillHints.password,
                ],
                onSubmitted: busy ? null : (_) => _send(),
                decoration: InputDecoration(
                  labelText: texts.password,
                  helperText: widget.isNewAccount ? texts.passwordHelp : null,
                  errorText: onPassword ? message : null,
                  errorMaxLines: 3,
                  suffixIcon: IconButton(
                    tooltip: _hidden ? texts.showPassword : texts.hidePassword,
                    icon: Icon(
                      _hidden ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (message != null && !onEmail && !onPassword)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
              FilledButton(
                onPressed: busy ? null : _send,
                child: Text(busy ? texts.oneMoment : title),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
