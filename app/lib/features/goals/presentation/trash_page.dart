import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/presentation/trash_cubit.dart';

class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  Future<void> _restore(BuildContext context, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = AppLocalizations.of(context);
    final restored = await context.read<TrashCubit>().restore(id);
    messenger.showSnackBar(
      SnackBar(content: Text(restored ? texts.goalRestored : texts.notSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget message(String text) => Padding(
      padding: const EdgeInsets.all(18),
      child: Text(text, style: theme.textTheme.bodyMedium),
    );
    return Scaffold(
      appBar: AppBar(title: Text(texts.trash)),
      body: BlocBuilder<TrashCubit, TrashState>(
        builder: (context, state) => switch (state) {
          TrashLoading() => const SizedBox.shrink(),
          TrashEmpty() => message(texts.trashEmpty),
          TrashError() => message(texts.loadFailed),
          TrashReady(:final goals) => ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              for (final (goal, daysLeft) in goals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal.details.text,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            texts.daysLeft(daysLeft),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton.icon(
                              icon: const Icon(Icons.restore),
                              label: Text(texts.restore),
                              onPressed: () => _restore(context, goal.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        },
      ),
    );
  }
}
