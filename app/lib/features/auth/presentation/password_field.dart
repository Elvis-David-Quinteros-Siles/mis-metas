import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';

/// Los caracteres que pide RF-01.1.
const enoughPassword = 10;

/// Los que ya cuentan, hasta [enoughPassword].
int typedOf(String password) => min(enoughPassword, password.length);

/// Contraseña que se puede mostrar. Si es nueva, dice cuánto le falta
/// (RF-15.5).
class PasswordField extends StatelessWidget {
  const PasswordField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hidden,
    required this.isNew,
    required this.onToggle,
    required this.onChanged,
    this.onSubmitted,
    this.error,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool hidden;
  final bool isNew;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          obscureText: hidden,
          textInputAction: TextInputAction.done,
          autofillHints: [
            if (isNew) AutofillHints.newPassword else AutofillHints.password,
          ],
          onSubmitted: (_) => onSubmitted?.call(),
          decoration: InputDecoration(
            labelText: label,
            errorText: error,
            errorMaxLines: 3,
            suffixIcon: IconButton(
              tooltip: hidden ? texts.showPassword : texts.hidePassword,
              icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
              onPressed: onToggle,
            ),
          ),
        ),
        if (isNew && error == null) _PasswordLength(typedOf(controller.text)),
      ],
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
              for (var i = 0; i < enoughPassword; i++)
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
              enoughPassword => texts.passwordReady,
              _ => texts.passwordMissing(enoughPassword - typed),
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
