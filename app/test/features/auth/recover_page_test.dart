import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/app.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/fake_local_data.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeAuthRepository repositorio;
  late FakeLocalData local;

  setUp(() {
    repositorio = FakeAuthRepository();
    local = FakeLocalData();
    useFakes(goals: FakeGoalsRepository(), auth: repositorio, local: local);
  });
  tearDown(getIt.reset);

  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto));
    await tester.tap(find.text(texto));
    await tester.pumpAndSettle();
  }

  /// Desde «Iniciar sesión», con el correo ya escrito.
  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(const MisMetasApp());
    await tester.pumpAndSettle();
    await tocar(tester, 'Iniciar sesión');
    await tester.enterText(find.byType(TextField).first, 'ana@ejemplo.com');
    await tocar(tester, '¿Olvidaste tu contraseña?');
  }

  Future<void> pedirCodigo(WidgetTester tester) async {
    await abrir(tester);
    await tocar(tester, 'Enviar código');
  }

  SolScene sol(WidgetTester tester) => tester.widget(find.byType(SolScene));
  final codigo = find.byType(TextField).at(0);
  final clave = find.byType(TextField).at(1);

  testWidgets('rf24.3 con el código y una contraseña nueva se entra', (
    tester,
  ) async {
    await pedirCodigo(tester);
    expect(repositorio.codesFor, ['ana@ejemplo.com']);
    expect(
      find.text('Si hay una cuenta con ese correo, te enviamos un código.'),
      findsOneWidget,
    );

    await tester.enterText(codigo, '482 913');
    await tester.enterText(clave, 'una clave nueva');
    await tester.pumpAndSettle();
    expect(sol(tester).mood, SolMood.covering);
    await tocar(tester, 'Cambiar y entrar');

    expect(repositorio.resetWith, (
      'ana@ejemplo.com',
      '482913',
      'una clave nueva',
    ));
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('rf24.7 recuperar no borra los cambios del teléfono', (
    tester,
  ) async {
    local
      ..currentOwner = 'ana'
      ..goals = true;
    await pedirCodigo(tester);
    await tester.enterText(codigo, '482913');
    await tester.enterText(clave, 'una clave nueva');
    await tocar(tester, 'Cambiar y entrar');
    expect(find.byType(TodayPage), findsOneWidget);
    expect(local.clears, 0);
  });

  testWidgets('rf24.4 un código que no sirve lo dice y Sol acompaña', (
    tester,
  ) async {
    await pedirCodigo(tester);
    repositorio.nextFailure = AuthFailure.codeInvalid;
    await tester.enterText(codigo, '111111');
    await tester.enterText(clave, 'una clave nueva');
    await tocar(tester, 'Cambiar y entrar');
    const mensaje = 'Ese código no sirve. Revísalo o pide otro.';
    expect(find.text(mensaje), findsOneWidget);
    expect(sol(tester).mood, SolMood.tender);

    await tester.enterText(codigo, '11111');
    await tester.pumpAndSettle();
    expect(find.text(mensaje), findsNothing);
  });

  testWidgets('rf24.4 un código incompleto no se envía', (tester) async {
    await pedirCodigo(tester);
    await tester.enterText(codigo, '4829');
    await tester.enterText(clave, 'una clave nueva');
    await tocar(tester, 'Cambiar y entrar');
    expect(repositorio.resetWith, isNull);
    expect(
      find.text('Ese código no sirve. Revísalo o pide otro.'),
      findsOneWidget,
    );
  });

  testWidgets('rnf03 el código es un solo campo para el lector', (
    tester,
  ) async {
    final lector = tester.ensureSemantics();
    await pedirCodigo(tester);
    await tester.enterText(codigo, '4829');
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Código de 6 cifras')),
      isSemantics(isTextField: true, value: '4829'),
    );
    lector.dispose();
  });

  testWidgets('rf24.3 una contraseña corta no gasta el código', (tester) async {
    await pedirCodigo(tester);
    await tester.enterText(codigo, '482913');
    await tester.enterText(clave, 'corta');
    await tester.pumpAndSettle();
    expect(find.text('Vas bien, faltan 5'), findsOneWidget);
    await tocar(tester, 'Cambiar y entrar');
    expect(repositorio.resetWith, isNull);
    expect(find.text('Usa de 10 a 128 caracteres.'), findsOneWidget);
  });

  testWidgets('rf24.2 pedir otro código avisa que el anterior no sirve', (
    tester,
  ) async {
    await pedirCodigo(tester);
    await tester.enterText(codigo, '482913');
    await tocar(tester, 'Pedir otro código');
    expect(repositorio.codesFor, hasLength(2));
    expect(
      find.text('Te enviamos otro código. El anterior ya no sirve.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(codigo).controller!.text, isEmpty);
  });

  testWidgets('rf24.5 con demasiados códigos se queda y lo explica', (
    tester,
  ) async {
    await pedirCodigo(tester);
    repositorio.nextFailure = AuthFailure.rateLimited;
    await tocar(tester, 'Pedir otro código');
    expect(
      find.text('Ya pediste varios códigos. Usa el último o espera una hora.'),
      findsOneWidget,
    );
    expect(find.text('Cambiar y entrar'), findsOneWidget);
  });

  testWidgets('rf24.1 un correo mal escrito no se envía', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 'ana');
    await tocar(tester, 'Enviar código');
    expect(repositorio.codesFor, isEmpty);
    expect(
      find.text('Revisa el correo, por ejemplo ana@correo.com.'),
      findsOneWidget,
    );
  });

  testWidgets('rf24.1 sin servicio de correo lo dice', (tester) async {
    repositorio.nextFailure = AuthFailure.mailUnavailable;
    await abrir(tester);
    await tocar(tester, 'Enviar código');
    expect(
      find.text('Ahora no podemos enviar correos. Inténtalo más tarde.'),
      findsOneWidget,
    );
  });

  testWidgets('rf24.1 atrás permite corregir el correo y luego salir', (
    tester,
  ) async {
    await pedirCodigo(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Te ayudo a volver'), findsOneWidget);
    expect(find.text('ana@ejemplo.com'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('¡Qué bueno verte!'), findsOneWidget);
  });

  testWidgets('rf24.1 al crear una cuenta no se ofrece recuperar', (
    tester,
  ) async {
    await tester.pumpWidget(const MisMetasApp());
    await tester.pumpAndSettle();
    await tocar(tester, 'Crear cuenta');
    expect(find.text('¿Olvidaste tu contraseña?'), findsNothing);
  });
}
