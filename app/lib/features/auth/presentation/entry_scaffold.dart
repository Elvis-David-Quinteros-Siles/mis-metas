import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';

/// Sol arriba y un formulario debajo: así son las pantallas para entrar.
class EntryScaffold extends StatelessWidget {
  const EntryScaffold({
    required this.stage,
    required this.mood,
    required this.look,
    required this.title,
    required this.children,
    this.onBack,
    super.key,
  });

  final int stage;
  final SolMood mood;
  final Offset look;
  final String title;
  final List<Widget> children;

  /// Sin él, vuelve a la pantalla anterior.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, screen) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SolScene(
              stage: stage,
              mood: mood,
              look: look,
              // Con el teclado abierto se encoge, pero no se va.
              child: SizedBox(
                // Entero: si no, se ve una línea entre las dos partes.
                height: (screen.maxHeight * 0.36).floorToDouble(),
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: BackButton(
                      color: theme.extension<SkyColors>()!.stages.last.text,
                      onPressed: onBack,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: AutofillGroup(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    8,
                    24,
                    16 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: theme.appBarTheme.titleTextStyle?.copyWith(
                          fontSize: 28,
                          height: 1.2,
                        ),
                      ),
                    ),
                    ...children,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hacia dónde mira Sol mientras se escribe el correo (RF-15.4).
Offset lookAt(String email) =>
    Offset((email.length * 0.5 - 5).clamp(-5, 6).toDouble(), 6);

/// Un mensaje que el lector de pantalla lee en cuanto aparece.
class EntryMessage extends StatelessWidget {
  const EntryMessage(this.text, {this.isError = true, super.key});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: isError
              ? theme.colorScheme.error
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
