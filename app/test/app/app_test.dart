import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/app.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';

import '../support/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() {
    configureDependencies();
    getIt.unregister<AuthRepository>();
    repository = FakeAuthRepository();
    getIt.registerSingleton<AuthRepository>(repository);
  });
  tearDown(getIt.reset);

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const MisMetasApp());
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String email, String password) async {
    await tester.enterText(find.byType(TextField).at(0), email);
    await tester.enterText(find.byType(TextField).at(1), password);
  }

  testWidgets('t004 con sesión abre en Hoy y en español', (tester) async {
    repository.session = true;
    await open(tester);
    expect(find.text('Hoy'), findsOneWidget);
    final context = tester.element(find.text('Hoy'));
    expect(Localizations.localeOf(context).languageCode, 'es');
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Cancelar');
  });

  testWidgets('rf13 por defecto se usa el tema del teléfono', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    repository.session = true;
    await open(tester);
    final context = tester.element(find.text('Hoy'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('rf01.1 crear una cuenta lleva a Hoy', (tester) async {
    await open(tester);
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await fill(tester, 'ana@ejemplo.com', 'una clave larga');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Hoy'), findsOneWidget);
  });

  testWidgets('rf01.1 el error aparece junto al campo', (tester) async {
    await open(tester);
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await fill(tester, 'ana@ejemplo.com', 'corta');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Usa de 10 a 128 caracteres.'), findsOneWidget);
  });

  testWidgets('rf01.2 un solo mensaje para credenciales malas', (tester) async {
    repository.nextFailure = AuthFailure.invalidCredentials;
    await open(tester);
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    await fill(tester, 'ana@ejemplo.com', 'otra clave larga');
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(
      find.text('El correo o la contraseña no coinciden.'),
      findsOneWidget,
    );
  });

  testWidgets('rf01.4 sesión rechazada pide iniciar sesión', (tester) async {
    repository.session = true;
    await open(tester);
    repository.rejected.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión otra vez para continuar.'), findsOneWidget);
  });

  testWidgets('rf01.5 y rf01.6 Ajustes cierra sesión y borra la cuenta', (
    tester,
  ) async {
    repository.session = true;
    await open(tester);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Borrar mi cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'una clave larga');
    await tester.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await tester.pumpAndSettle();
    expect(repository.session, isFalse);
    expect(find.text('Crear cuenta'), findsOneWidget);
  });

  testWidgets('rnf03 el acceso cumple las guías de accesibilidad', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
