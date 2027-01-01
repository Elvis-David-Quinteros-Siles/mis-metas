import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/option_switch.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/auth_texts.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/pause_widgets.dart';
import 'package:mismetas/features/reminders/presentation/reminders_cubit.dart';
import 'package:mismetas/features/settings/domain/goal_limit.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';
import 'package:mismetas/features/settings/presentation/goal_limit_cubit.dart';
import 'package:mismetas/features/settings/presentation/pause_all_cubit.dart';
import 'package:mismetas/features/settings/presentation/phrase_cubit.dart';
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              const _ThemeSelector(),
              const SizedBox(height: 16),
              const _GoalSettings(),
              const SizedBox(height: 14),
              _Group([
                const _PhraseSwitch(),
                _Row(
                  icon: Icons.notifications_outlined,
                  title: texts.reminders,
                  subtitle: _reminderTimes(context),
                  onTap: () => context.push(Routes.reminders),
                ),
                _Row(
                  icon: Icons.restore,
                  title: texts.trash,
                  subtitle: texts.trashHelp,
                  onTap: () => context.push(Routes.trash),
                ),
              ]),
              const SizedBox(height: 14),
              _Group([
                _Row(
                  icon: Icons.logout,
                  title: texts.signOut,
                  onTap: busy
                      ? null
                      : () => context.read<AuthBloc>().add(
                          const SignOutRequested(),
                        ),
                ),
                _Row(
                  icon: Icons.delete_outline,
                  title: texts.deleteAccount,
                  subtitle: texts.deleteAccountHelp,
                  onTap: busy ? null : () => _deleteAccount(context),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }

  /// «7:40 y 20:40», solo con los avisos encendidos.
  static String _reminderTimes(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final settings = context.watch<RemindersCubit>().state.settings;
    final times = [
      for (final (time, isOn) in [
        (settings.morningTime, settings.morningEnabled),
        (settings.eveningTime, settings.eveningEnabled),
      ])
        if (isOn)
          TimeOfDay(hour: time.hour, minute: time.minute).format(context),
    ];
    return switch (times) {
      [final morning, final evening] => texts.bothTimes(morning, evening),
      [final only] => only,
      _ => texts.remindersOff,
    };
  }
}

/// Áreas y «Pausar todas» (RF-25.2, RF-26.2).
class _GoalSettings extends StatelessWidget {
  const _GoalSettings();

  Future<void> _pauseAll(BuildContext context, PauseAllState state) async {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<PauseAllCubit>();
    final bool isDone;
    if (state.canPause) {
      final pause = await showPauseSheet(
        context,
        title: texts.pauseAllTitle,
        open: texts.pauseAllOpen,
        today: cubit.today,
      );
      if (pause == null) return;
      isDone = await cubit.pauseAll(pause.until);
    } else {
      isDone = await cubit.resumeAll();
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            !isDone
                ? texts.notSaved
                : state.canPause
                ? texts.pauseAllDone
                : texts.resumeAllDone,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final pauses = context.watch<PauseAllCubit>().state;
    final names = [
      for (final area in context.watch<AreasCubit>().state.areas)
        texts.areaName(area),
    ];
    return _Group([
      _Row(
        icon: Icons.label_outline,
        title: texts.areas,
        subtitle: names.length > 3
            ? texts.areasAndMore(names.take(3).join(', '), names.length - 3)
            : names.join(', '),
        onTap: () => context.push(Routes.areas),
      ),
      if (pauses.canPause || pauses.canResume)
        _Row(
          icon: pauses.canPause ? Icons.pause : Icons.play_arrow_outlined,
          title: pauses.canPause ? texts.pauseAll : texts.resumeAll,
          subtitle: pauses.canPause ? texts.pauseAllHelp : texts.resumeAllHelp,
          onTap: () => unawaited(_pauseAll(context, pauses)),
        ),
      const _GoalLimitRow(),
    ]);
  }
}

/// Desde cuántas metas se sugiere empezar con menos (RF-26.6).
class _GoalLimitRow extends StatelessWidget {
  const _GoalLimitRow();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cubit = context.watch<GoalLimitCubit>();
    final limit = cubit.state;
    Widget button(IconData icon, String tooltip, int value) => IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      color: colors.primary,
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerLow,
        minimumSize: const Size.square(48),
      ),
      onPressed: GoalLimit.allows(value)
          ? () => unawaited(cubit.choose(value))
          : null,
    );
    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, texts.fewerGoals, limit - 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ExcludeSemantics(
            child: Text('$limit', style: theme.textTheme.titleMedium),
          ),
        ),
        button(Icons.add, texts.moreGoals, limit + 1),
      ],
    );
    final isLarge = isLargeText(context);
    final tile = _Row(
      icon: Icons.tune,
      title: texts.goalLimit,
      subtitle: texts.goalLimitHelp(limit),
      trailing: isLarge ? const SizedBox.shrink() : stepper,
    );
    return Semantics(
      liveRegion: true,
      child: isLarge
          ? Column(
              children: [
                tile,
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: stepper,
                ),
              ],
            )
          : tile,
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.primaryContainer,
    borderRadius: BorderRadius.circular(26),
    clipBehavior: Clip.antiAlias,
    child: Column(children: rows),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.onTap,
    this.subtitle,
    this.trailing,
  });

  /// En lugar de la flecha, si no abre nada.
  final Widget? trailing;

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      minTileHeight: 64,
      leading: Icon(icon),
      iconColor: theme.colorScheme.primary,
      title: Text(title),
      titleTextStyle: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w800,
        fontVariations: const [FontVariation.weight(800)],
      ),
      subtitle: switch (subtitle) {
        final text? => Text(text),
        null => null,
      },
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontSize: 14,
        height: 20 / 14,
      ),
      trailing:
          trailing ??
          Icon(Icons.chevron_right, color: theme.colorScheme.onSurface),
      enabled: onTap != null || trailing != null,
      onTap: onTap,
    );
  }
}

class _PhraseSwitch extends StatelessWidget {
  const _PhraseSwitch();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTileTheme.merge(
      minTileHeight: 64,
      iconColor: theme.colorScheme.primary,
      titleTextStyle: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w800,
        fontVariations: const [FontVariation.weight(800)],
      ),
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontSize: 14,
        height: 20 / 14,
      ),
      child: SwitchListTile(
        secondary: const Icon(Icons.format_quote_rounded),
        title: Text(texts.phraseSetting),
        subtitle: Text(texts.phraseSettingHelp),
        value: context.watch<PhraseCubit>().state,
        onChanged: (shown) =>
            unawaited(context.read<PhraseCubit>().show(shown: shown)),
      ),
    );
  }
}

/// El paisaje muestra cómo se verá la app.
class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          child: Semantics(
            header: true,
            child: Text(
              texts.theme,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SolScene(
            stage: isDark ? 0 : 5,
            mood: isDark ? SolMood.moon : SolMood.greeting,
            sheet: false,
            child: const SizedBox(height: 180),
          ),
        ),
        const SizedBox(height: 12),
        OptionSwitch(
          options: {
            ThemeChoice.light: texts.themeLight,
            ThemeChoice.system: texts.themeSystem,
            ThemeChoice.dark: texts.themeDark,
          },
          selected: context.watch<ThemeCubit>().state,
          onSelected: (choice) =>
              unawaited(context.read<ThemeCubit>().choose(choice)),
        ),
      ],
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
