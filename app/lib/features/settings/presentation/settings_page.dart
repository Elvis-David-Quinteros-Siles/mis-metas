import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';
import 'package:mismetas/features/settings/presentation/theme_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _deleteAccount(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final state = bloc.state;
    final withGoogle = state is SignedIn && state.withGoogle;
    final password = await showDialog<String>(
      context: context,
      builder: (context) => _DeleteAccountDialog(withGoogle: withGoogle),
    );
    if (password == null) return;
    bloc.add(
      withGoogle
          ? const AccountDeletionRequested.withGoogle()
          : AccountDeletionRequested(password),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final texts = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.signOutQuestion),
        content: Text(texts.signOutPending),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(texts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(texts.signOut),
          ),
        ],
      ),
    );
    if (confirmed ?? false) bloc.add(const SignOutRequested(confirmed: true));
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state case SignedIn(confirmSignOut: true)) {
          unawaited(_confirmSignOut(context));
        }
        if (state case SignedIn(:final failure?)) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(texts.authFailure(failure))));
        }
      },
      builder: (context, state) {
        final busy = state is SignedIn && state.busy;
        return Scaffold(
          appBar: AppBar(title: Text(texts.settingsTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            children: [
              const _ThemeSelector(),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_outlined),
                      title: Text(texts.reminders),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Routes.reminders),
                    ),
                    ListTile(
                      leading: const Icon(Icons.restore),
                      title: Text(texts.trash),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Routes.trash),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: Text(texts.signOut),
                      enabled: !busy,
                      onTap: () => context.read<AuthBloc>().add(
                        const SignOutRequested(),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(texts.deleteAccount),
                      enabled: !busy,
                      iconColor: Theme.of(context).colorScheme.error,
                      textColor: Theme.of(context).colorScheme.error,
                      onTap: () => _deleteAccount(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return RadioGroup<ThemeChoice>(
      groupValue: context.watch<ThemeCubit>().state,
      onChanged: (choice) =>
          unawaited(context.read<ThemeCubit>().choose(choice!)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Semantics(
              header: true,
              child: Text(
                texts.theme,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (final choice in ThemeChoice.values)
                  RadioListTile(
                    value: choice,
                    title: Text(switch (choice) {
                      ThemeChoice.system => texts.themeSystem,
                      ThemeChoice.light => texts.themeLight,
                      ThemeChoice.dark => texts.themeDark,
                    }),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.withGoogle});

  final bool withGoogle;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(texts.deleteAccountQuestion),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.withGoogle)
            Text(texts.deleteAccountWithGoogle)
          else ...[
            Text(texts.deleteAccountExplanation),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(labelText: texts.password),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_password.text),
          child: Text(texts.delete),
        ),
      ],
    );
  }
}
