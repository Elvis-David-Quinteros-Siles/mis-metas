import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/google_entry.dart';
import 'package:mismetas/features/today/presentation/sunrise.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final expired = context.select<AuthBloc, bool>(
      (bloc) => switch (bloc.state) {
        SignedOut(:final expired) => expired,
        _ => false,
      },
    );
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, screen) {
          final scene = (screen.maxHeight * 0.42).floorToDouble();
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Sunrise(
                  progress: 1,
                  sceneHeight: scene * 0.8,
                  child: SizedBox(height: scene),
                ),
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        texts.appTitle,
                        style: theme.textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        expired ? texts.authExpired : texts.welcomeMessage,
                        style: theme.textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),
                      if (context.read<AuthBloc>().googleAvailable) ...[
                        const GoogleEntry(),
                        const SizedBox(height: 12),
                      ],
                      FilledButton(
                        onPressed: () => context.push(Routes.signUp),
                        child: Text(texts.signUp, textAlign: TextAlign.center),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => context.push(Routes.signIn),
                        child: Text(texts.signIn, textAlign: TextAlign.center),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
