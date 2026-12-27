import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';

/// Botón «Continuar con Google», con sus errores y el paso para unir una cuenta
/// que ya existe (RF-01.9).
class GoogleEntry extends StatefulWidget {
  const GoogleEntry({this.enabled = true, this.onAsked, super.key});

  final bool enabled;

  /// La persona eligió Google: los errores de ahora en adelante son de aquí.
  final VoidCallback? onAsked;

  @override
  State<GoogleEntry> createState() => _GoogleEntryState();
}

class _GoogleEntryState extends State<GoogleEntry> {
  /// Un error de los otros formularios no se muestra aquí.
  bool _asked = false;

  void _enter({String? password}) {
    setState(() => _asked = true);
    widget.onAsked?.call();
    context.read<AuthBloc>().add(GoogleRequested(password: password));
  }

  Future<void> _link() async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => const _LinkDialog(),
    );
    if (password != null && mounted) _enter(password: password);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (_, state) => _asked,
      listener: (context, state) {
        if (state case SignedOut(failure: AuthFailure.linkRequired)) {
          unawaited(_link());
        }
      },
      builder: (context, state) {
        final busy = _asked && state is SignedOut && state.busy;
        final failure = _asked && state is SignedOut ? state.failure : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              style: _style(theme.brightness),
              onPressed: busy || !widget.enabled ? null : _enter,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/google.png',
                    width: 20,
                    height: 20,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      busy ? texts.oneMoment : texts.continueWithGoogle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            if (failure != null && failure != AuthFailure.linkRequired)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    texts.authFailure(failure),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Colores que Google pide para su botón.
  static ButtonStyle _style(Brightness brightness) {
    final (fill, line, text) = switch (brightness) {
      Brightness.light => (
        const Color(0xFFFFFFFF),
        const Color(0xFF747775),
        const Color(0xFF1F1F1F),
      ),
      Brightness.dark => (
        const Color(0xFF131314),
        const Color(0xFF8E918F),
        const Color(0xFFE3E3E3),
      ),
    };
    return OutlinedButton.styleFrom(
      backgroundColor: fill,
      foregroundColor: text,
      side: BorderSide(color: line),
    );
  }
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _send() => Navigator.of(context).pop(_password.text);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(texts.linkTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(texts.linkExplanation),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(labelText: texts.password),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _send, child: Text(texts.link)),
      ],
    );
  }
}
