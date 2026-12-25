import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';

/// Entró una cuenta distinta de la que tiene metas en este teléfono (S-11).
class OtherOwnerPage extends StatelessWidget {
  const OtherOwnerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<AuthBloc>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(texts.otherOwnerTitle, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  texts.otherOwnerExplanation,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => bloc.add(const PhoneTakenOver()),
                  child: Text(texts.deleteAndContinue),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => bloc.add(const EntryCancelled()),
                  child: Text(texts.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
