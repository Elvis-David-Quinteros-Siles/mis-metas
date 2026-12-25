import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';

class MisMetasApp extends StatelessWidget {
  const MisMetasApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    routerConfig: getIt<GoRouter>(),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
  );
}
