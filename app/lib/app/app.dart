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
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';

class MisMetasApp extends StatefulWidget {
  const MisMetasApp({super.key});

  @override
  State<MisMetasApp> createState() => _MisMetasAppState();
}

class _MisMetasAppState extends State<MisMetasApp> {
  late final _auth = getIt<AuthBloc>()..add(const AuthStarted());
  late final _theme = getIt<ThemeCubit>();
  late final _sync = getIt<SyncCubit>();
  late final StreamSubscription<AuthState> _sessions;
  late final _lifecycle = AppLifecycleListener(onResume: _sync.synchronize);
  late final _routing = AuthRouting(_auth);
  late final _router = buildRouter(_routing);

  @override
  void initState() {
    super.initState();
    unawaited(_theme.load());
    _lifecycle;
    _sessions = _auth.stream.listen(
      (state) => state is SignedIn ? _sync.start() : _sync.stop(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_sessions.cancel());
    _router.dispose();
    _routing.dispose();
    unawaited(_auth.close());
    unawaited(_theme.close());
    unawaited(_sync.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _auth),
      BlocProvider.value(value: _theme),
      BlocProvider.value(value: _sync),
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
