import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/google_entry.dart';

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
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(
                  child: SolScene(
                    stage: 5,
                    mood: SolMood.greeting,
                    child: _Title(),
                  ),
                ),
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        expired ? texts.authExpired : texts.welcomeMessage,
                        style: theme.appBarTheme.titleTextStyle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      if (context.read<AuthBloc>().googleAvailable) ...[
                        const GoogleEntry(),
                        const SizedBox(height: 12),
                      ],
                      const _EmailEntry(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      // Con letra grande el nombre es más alto, y Sol va debajo.
      constraints: BoxConstraints(
        minHeight: 260 + MediaQuery.textScalerOf(context).scale(70),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: SafeArea(
          bottom: false,
          minimum: const EdgeInsets.fromLTRB(24, 40, 24, 0),
          // El nombre queda siempre en una línea, sobre el cielo.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppLocalizations.of(context).appTitle,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontSize: 44,
                height: 1.1,
                color: theme.extension<SkyColors>()!.stages.last.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Crear cuenta» e «Iniciar sesión», juntos si caben.
class _EmailEntry extends StatelessWidget {
  const _EmailEntry();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final style = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
    final signUp = FilledButton(
      style: style,
      onPressed: () => context.push(Routes.signUp),
      child: Text(texts.signUp, textAlign: TextAlign.center),
    );
    final colors = Theme.of(context).colorScheme;
    final signIn = FilledButton.tonal(
      style: style.copyWith(
        backgroundColor: WidgetStatePropertyAll(colors.primaryContainer),
        foregroundColor: WidgetStatePropertyAll(colors.onPrimaryContainer),
      ),
      onPressed: () => context.push(Routes.signIn),
      child: Text(texts.signIn, textAlign: TextAlign.center),
    );
    return MediaQuery.textScalerOf(context).scale(10) > 12
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [signUp, const SizedBox(height: 12), signIn],
          )
        : Row(
            children: [
              Expanded(child: signUp),
              const SizedBox(width: 12),
              Expanded(child: signIn),
            ],
          );
  }
}
