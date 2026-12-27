import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/reminders/presentation/reminders_cubit.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';
import 'package:mismetas/features/settings/presentation/phrase_cubit.dart';
import 'package:mismetas/features/settings/presentation/theme_cubit.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';

class MisMetasApp extends StatefulWidget {
  const MisMetasApp({super.key});

  @override
  State<MisMetasApp> createState() => _MisMetasAppState();
}

class _MisMetasAppState extends State<MisMetasApp> {
  late final _auth = getIt<AuthBloc>()..add(const AuthStarted());
  late final _theme = getIt<ThemeCubit>();
  late final _phrase = getIt<PhraseCubit>();
  late final _sync = getIt<SyncCubit>();
  late final _reminders = getIt<RemindersCubit>();
  late final _progress = getIt<ProgressCubit>();
  late final _timer = getIt<TimerBloc>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final StreamSubscription<void> _openedReminders;
  late final StreamSubscription<AuthState> _sessions;
  late final StreamSubscription<TimerState> _timers;
  late final StreamSubscription<void> _openedTimer;
  late final StreamSubscription<ProgressState> _celebrations;
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      _sync.synchronize();
      _reminders.refresh();
      _timer.add(const TimerTicked());
    },
  );
  late final _routing = AuthRouting(_auth);
  late final _router = buildRouter(_routing);

  @override
  void initState() {
    super.initState();
    unawaited(_theme.load());
    unawaited(_phrase.load());
    _lifecycle;
    _sessions = _auth.stream.listen((state) {
      if (state is SignedIn) {
        _sync.start();
        _reminders.start();
        _progress.start();
        _timer.add(const TimerRestored());
      } else {
        _sync.stop();
        _reminders.stop();
        _progress.stop();
        if (state is! AuthLoading) _timer.add(const TimerSignedOut());
      }
    });
    // La pantalla muestra todas las que haya: se abre solo con la primera.
    var celebrating = false;
    _celebrations = _progress.stream.listen((state) {
      final wasCelebrating = celebrating;
      celebrating = state.celebrations.isNotEmpty;
      if (celebrating && !wasCelebrating) {
        unawaited(_router.push(Routes.celebration));
      }
    });
    _timers = _timer.stream.listen(_onTimer);
    _openedTimer = _timer.opened.listen((_) {
      if (_timer.state is TimerActive && !_isFocusOpen) {
        unawaited(_router.push(Routes.focus));
      }
    });
    // Tocar un aviso abre Hoy, aunque la app estuviera en otra pantalla.
    _openedReminders = _reminders.opened.listen(
      (_) => _router.go(Routes.today),
    );
  }

  bool get _isFocusOpen =>
      _router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation ==
      Routes.focus;

  /// Si terminó fuera del modo enfoque, se dice sin interrumpir (RF-21.4).
  Future<void> _onTimer(TimerState state) async {
    if (state is! TimerCompleted || _isFocusOpen) return;
    // Al abrir la app, Hoy todavía no está en pantalla.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final messenger = _messenger.currentState;
    if (messenger == null) return;
    final texts = AppLocalizations.of(messenger.context);
    messenger.clearSnackBars();
    final shown = messenger.showSnackBar(
      SnackBar(
        content: Text(texts.timerDone(state.goal.goal.details.text)),
        duration: const Duration(seconds: 8),
        persist: false,
        action: SnackBarAction(
          label: texts.undo,
          onPressed: () => _timer.add(const TimerUndone()),
        ),
      ),
    );
    unawaited(
      shown.closed.then((_) {
        if (!_timer.isClosed) _timer.add(const TimerDismissed());
      }),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_sessions.cancel());
    unawaited(_openedReminders.cancel());
    unawaited(_openedTimer.cancel());
    unawaited(_timers.cancel());
    unawaited(_celebrations.cancel());
    _router.dispose();
    _routing.dispose();
    unawaited(_auth.close());
    unawaited(_theme.close());
    unawaited(_phrase.close());
    unawaited(_sync.close());
    unawaited(_reminders.close());
    unawaited(_progress.close());
    unawaited(_timer.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _auth),
      BlocProvider.value(value: _theme),
      BlocProvider.value(value: _phrase),
      BlocProvider.value(value: _sync),
      BlocProvider.value(value: _reminders),
      BlocProvider.value(value: _progress),
      BlocProvider.value(value: _timer),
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
        scaffoldMessengerKey: _messenger,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
      ),
    ),
  );
}
