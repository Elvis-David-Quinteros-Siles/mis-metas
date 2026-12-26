import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/reminders/presentation/reminders_cubit.dart';

class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  static Future<void> _setExact(BuildContext context, bool exact) async {
    final cubit = context.read<RemindersCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final texts = AppLocalizations.of(context);
    if (!await cubit.useExact(exact: exact)) {
      messenger.showSnackBar(SnackBar(content: Text(texts.exactNotAllowed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<RemindersCubit>();
    final state = context.watch<RemindersCubit>().state;
    final settings = state.settings;
    return Scaffold(
      appBar: AppBar(title: Text(texts.reminders)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: Text(texts.remindersExplanation),
          ),
          if (!state.allowed) const _NotAllowed(),
          _TimeRow(
            title: texts.morningReminderSetting,
            time: settings.morningTime,
            enabled: settings.morningEnabled,
            onTime: (time) => cubit.save(settings.copyWith(morningTime: time)),
            onEnabled: (on) =>
                cubit.save(settings.copyWith(morningEnabled: on)),
          ),
          _TimeRow(
            title: texts.eveningReminderSetting,
            time: settings.eveningTime,
            enabled: settings.eveningEnabled,
            onTime: (time) => cubit.save(settings.copyWith(eveningTime: time)),
            onEnabled: (on) =>
                cubit.save(settings.copyWith(eveningEnabled: on)),
          ),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(texts.showGoalsInReminder),
                  subtitle: Text(texts.showGoalsInReminderHelp),
                  value: state.options.showGoals,
                  onChanged: (show) => unawaited(cubit.showGoals(show: show)),
                ),
                SwitchListTile(
                  title: Text(texts.exactTime),
                  subtitle: Text(texts.exactTimeHelp),
                  value: state.options.exact,
                  onChanged: (exact) => unawaited(_setExact(context, exact)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotAllowed extends StatelessWidget {
  const _NotAllowed();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texts.remindersNotAllowed),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => unawaited(context.read<RemindersCubit>().allow()),
            child: Text(texts.allowReminders),
          ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.title,
    required this.time,
    required this.enabled,
    required this.onTime,
    required this.onEnabled,
  });

  final String title;
  final ReminderTime time;
  final bool enabled;
  final ValueChanged<ReminderTime> onTime;
  final ValueChanged<bool> onEnabled;

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: time.hour, minute: time.minute),
    );
    if (picked != null) onTime(ReminderTime(picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final label = TimeOfDay(
      hour: time.hour,
      minute: time.minute,
    ).format(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: Text(title),
              value: enabled,
              onChanged: onEnabled,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 12, 8),
              child: TextButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text(texts.changeTime(label)),
                onPressed: enabled ? () => unawaited(_pick(context)) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explica los avisos antes de pedir el permiso (RF-06.2).
class ReminderOffer extends StatelessWidget {
  const ReminderOffer({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.select((RemindersCubit c) => c.state.offer)) {
      return const SizedBox.shrink();
    }
    final texts = AppLocalizations.of(context);
    final cubit = context.read<RemindersCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(texts.reminderOffer),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: () => unawaited(cubit.allow()),
                    child: Text(texts.allowReminders),
                  ),
                  TextButton(
                    onPressed: () => unawaited(cubit.decline()),
                    child: Text(texts.notNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
