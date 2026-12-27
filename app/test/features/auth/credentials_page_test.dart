import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/app.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeAuthRepository repositorio;

  setUp(() {
    repositorio = FakeAuthRepository();
    useFakes(goals: FakeGoalsRepository(), auth: repositorio);
  });
  tearDown(getIt.reset);

  Future<void> abrir(WidgetTester tester, String boton) async {
    await tester.pumpWidget(const MisMetasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text(boton));
    await tester.pumpAndSettle();
  }

  SolScene sol(WidgetTester tester) => tester.widget(find.byType(SolScene));
  final correo = find.byType(TextField).at(0);
  final clave = find.byType(TextField).at(1);

  testWidgets('rf15.4 sigue el correo y se tapa los ojos con la contraseña', (
    tester,
  ) async {
    await abrir(tester, 'Iniciar sesión');
    expect(sol(tester).mood, SolMood.greeting);

    await tester.enterText(correo, 'a');
    await tester.pumpAndSettle();
    expect(sol(tester).mood, SolMood.watching);
    final alPrincipio = sol(tester).look.dx;
    await tester.enterText(correo, 'ana@ejemplo.com');
    await tester.pumpAndSettle();
    expect(sol(tester).look.dx, greaterThan(alPrincipio));

    await tester.enterText(clave, 'secreta');
    await tester.pumpAndSettle();
    expect(sol(tester).mood, SolMood.covering);
    await tester.tap(find.byTooltip('Mostrar la contraseña'));
    await tester.pumpAndSettle();
    expect(sol(tester).mood, SolMood.peeking);
  });

  testWidgets('rf15.2 con un error Sol acompaña', (tester) async {
    repositorio.nextFailure = AuthFailure.invalidCredentials;
    await abrir(tester, 'Iniciar sesión');
    await tester.enterText(correo, 'ana@ejemplo.com');
    await tester.enterText(clave, 'otra clave larga');
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(sol(tester).mood, SolMood.tender);
    // Al volver a escribir, sigue con lo suyo.
    await tester.enterText(clave, 'otra');
    await tester.pumpAndSettle();
    expect(sol(tester).mood, SolMood.covering);
  });

  testWidgets('rf15.5 dice cuántos caracteres faltan y Sol sube', (
    tester,
  ) async {
    await abrir(tester, 'Crear cuenta');
    expect(find.text('Usa 10 caracteres o más'), findsOneWidget);
    final antes = sol(tester).stage;
    await tester.enterText(clave, 'soles');
    await tester.pumpAndSettle();
    expect(find.text('Vas bien, faltan 5'), findsOneWidget);
    await tester.enterText(clave, 'soles y lu');
    await tester.pumpAndSettle();
    expect(find.text('¡Perfecta!'), findsOneWidget);
    expect(sol(tester).stage, greaterThan(antes));
  });

  testWidgets('rf01.8 se puede entrar con Google desde el formulario', (
    tester,
  ) async {
    await abrir(tester, 'Crear cuenta');
    await tester.ensureVisible(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('rf01 un error de Google no aparece dos veces', (tester) async {
    repositorio.nextFailure = AuthFailure.offline;
    await abrir(tester, 'Iniciar sesión');
    const mensaje = 'Sin conexión. Inténtalo cuando vuelva internet.';
    await tester.enterText(correo, 'ana@ejemplo.com');
    await tester.enterText(clave, 'una clave larga');
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text(mensaje), findsOneWidget);
    await tester.ensureVisible(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(find.text(mensaje), findsOneWidget);
  });

  testWidgets('rf01 se pasa de iniciar sesión a crear cuenta y se vuelve', (
    tester,
  ) async {
    await abrir(tester, 'Iniciar sesión');
    final crear = find.widgetWithText(TextButton, 'Crear cuenta');
    await tester.ensureVisible(crear);
    await tester.tap(crear);
    await tester.pumpAndSettle();
    expect(find.text('Empecemos juntos'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Mis metas'), findsOneWidget);
  });
}
