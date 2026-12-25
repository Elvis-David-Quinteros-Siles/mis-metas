import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/app.dart';
import 'package:mismetas/app/injection.dart';

void main() {
  setUp(configureDependencies);
  tearDown(getIt.reset);

  testWidgets('t004 la app abre en Hoy con textos en español', (tester) async {
    await tester.pumpWidget(const MisMetasApp());
    await tester.pumpAndSettle();

    expect(find.text('Hoy'), findsOneWidget);
    final contexto = tester.element(find.text('Hoy'));
    expect(Localizations.localeOf(contexto).languageCode, 'es');
    expect(MaterialLocalizations.of(contexto).cancelButtonLabel, 'Cancelar');
  });

  testWidgets('rf13 por defecto se usa el tema del teléfono', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const MisMetasApp());
    await tester.pumpAndSettle();

    final contexto = tester.element(find.text('Hoy'));
    expect(Theme.of(contexto).brightness, Brightness.dark);
  });
}
