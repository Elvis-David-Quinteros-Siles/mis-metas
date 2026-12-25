import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';
import 'package:mismetas/features/settings/presentation/theme_cubit.dart';

class MisMetasApp extends StatefulWidget {
  const MisMetasApp({super.key});

  @override
  State<MisMetasApp> createState() => _MisMetasAppState();
}

class _MisMetasAppState extends State<MisMetasApp> {
  late final _auth = getIt<AuthBloc>()..add(const AuthStarted());
  late final _theme = getIt<ThemeCubit>();
  late final _routing = AuthRouting(_auth);
  late final _router = buildRouter(_routing);

  @override
  void initState() {
    super.initState();
    unawaited(_theme.load());
  }

  @override
  void dispose() {
    _router.dispose();
    _routing.dispose();
    unawaited(_auth.close());
    unawaited(_theme.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _auth),
      BlocProvider.value(value: _theme),
    ],
    child: BlocBuilder<ThemeCubit, ThemeChoice>(
      builder: (context, theme) => MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        darkTheme: AppTheme.dark,
        themeMode: switch (theme) {
          ThemeChoice.system => ThemeMode.system,
          ThemeChoice.light => ThemeMode.light,
          ThemeChoice.dark => ThemeMode.dark,
        },
        routerConfig: _router,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
      ),
    ),
  );
}
