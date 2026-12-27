import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';
import 'package:mismetas/features/auth/presentation/google_entry.dart';

/// Los caracteres que pide RF-01.1.
const _enough = 10;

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
    final theme = Theme.of(context);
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
    final typed = min(_enough, _password.text.length);

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, screen) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SolScene(
              // Al crear la cuenta, Sol sube con cada carácter (RF-15.5).
              stage: isNew ? 2 + typed * 3 ~/ _enough : 5,
              mood: _mood(failure),
              look: Offset(min(6, _email.text.length * 0.5 - 5), 6),
              // Con el teclado abierto se encoge, pero no se va.
              child: SizedBox(
                // Entero: si no, se ve una línea entre las dos partes.
                height: (screen.maxHeight * 0.36).floorToDouble(),
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: BackButton(
                      color: theme.extension<SkyColors>()!.stages.last.text,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: AutofillGroup(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    8,
                    24,
                    16 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        isNew ? texts.newAccountTitle : texts.signInTitle,
                        style: theme.appBarTheme.titleTextStyle?.copyWith(
                          fontSize: 28,
                          height: 1.2,
                        ),
                      ),
                    ),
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
                    TextField(
                      controller: _password,
                      focusNode: _onPassword,
                      onChanged: _edited,
                      obscureText: _hidden,
                      textInputAction: TextInputAction.done,
                      autofillHints: [
                        if (isNew)
                          AutofillHints.newPassword
                        else
                          AutofillHints.password,
                      ],
                      onSubmitted: busy ? null : (_) => _send(),
                      decoration: InputDecoration(
                        labelText: texts.password,
                        errorText: onPassword ? message : null,
                        errorMaxLines: 3,
                        suffixIcon: IconButton(
                          tooltip: _hidden
                              ? texts.showPassword
                              : texts.hidePassword,
                          icon: Icon(
                            _hidden ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () => setState(() => _hidden = !_hidden),
                        ),
                      ),
                    ),
                    if (isNew && !onPassword) _PasswordLength(typed),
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
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Diez rayitas que se llenan, y cuántas faltan en texto.
class _PasswordLength extends StatelessWidget {
  const _PasswordLength(this.typed);

  final int typed;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 5,
            children: [
              for (var i = 0; i < _enough; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    height: 8,
                    decoration: ShapeDecoration(
                      color: i < typed ? colors.primary : colors.outlineVariant,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            switch (typed) {
              0 => texts.passwordHelp,
              _enough => texts.passwordReady,
              _ => texts.passwordMissing(_enough - typed),
            },
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
