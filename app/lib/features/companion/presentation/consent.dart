import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';

/// Muestra [builder] solo si la persona aceptó qué se envía (RF-23.1).
class ConsentGate extends StatefulWidget {
  const ConsentGate({required this.builder, super.key});

  final WidgetBuilder builder;

  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> {
  final _companion = getIt<CompanionUseCases>();
  late Future<bool> _accepted = _companion.accepted();

  Future<bool> _accept() async {
    await _companion.accept();
    return true;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _accepted,
    builder: (context, accepted) => switch (accepted.data) {
      null => const Scaffold(),
      true => widget.builder(context),
      false => _Consent(
        onAccept: () {
          final accepting = _accept();
          setState(() {
            _accepted = accepting;
          });
        },
      ),
    },
  );
}

class _Consent extends StatelessWidget {
  const _Consent({required this.onAccept});

  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SolHeader(
                      stage: 4,
                      mood: SolMood.greeting,
                      height: 120,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SceneTitle(texts.consentTitle),
                          const SizedBox(height: 8),
                          Text(texts.consentIntro),
                          for (final (icon, text) in [
                            (
                              Icons.chat_bubble_outline_rounded,
                              texts.consentMessage,
                            ),
                            (Icons.event_outlined, texts.consentGoals),
                            (Icons.schedule, texts.consentOrder),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _Line(icon, text),
                            ),
                          const SizedBox(height: 16),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: _Line(
                                Icons.lock_outline_rounded,
                                texts.consentNever,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: onAccept,
                    child: Text(
                      texts.consentAccept,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(texts.notNow),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 22,
        color: color ?? Theme.of(context).colorScheme.primary,
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
        ),
      ),
    ],
  );
}
