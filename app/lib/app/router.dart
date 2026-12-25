import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/credentials_page.dart';
import 'package:mismetas/features/auth/presentation/welcome_page.dart';
import 'package:mismetas/features/settings/presentation/settings_page.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

abstract final class Routes {
  static const loading = '/cargando';
  static const welcome = '/bienvenida';
  static const signUp = '/bienvenida/crear-cuenta';
  static const signIn = '/bienvenida/iniciar-sesion';
  static const today = '/';
  static const settings = '/ajustes';
}

/// Decide la pantalla según la sesión y avisa a las rutas cuando cambia.
class AuthRouting extends ChangeNotifier {
  AuthRouting(this._bloc) {
    _changes = _bloc.stream.listen((_) => notifyListeners());
  }

  final AuthBloc _bloc;
  late final StreamSubscription<AuthState> _changes;

  String? redirect(String location) => switch (_bloc.state) {
    AuthLoading() => location == Routes.loading ? null : Routes.loading,
    SignedOut() => location.startsWith(Routes.welcome) ? null : Routes.welcome,
    SignedIn() =>
      location.startsWith(Routes.welcome) || location == Routes.loading
          ? Routes.today
          : null,
  };

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }
}

GoRouter buildRouter(AuthRouting routing) => GoRouter(
  initialLocation: Routes.loading,
  refreshListenable: routing,
  redirect: (context, state) => routing.redirect(state.matchedLocation),
  routes: [
    GoRoute(
      path: Routes.loading,
      builder: (context, state) => const SizedBox.shrink(),
    ),
    GoRoute(
      path: Routes.welcome,
      builder: (context, state) => const WelcomePage(),
    ),
    GoRoute(
      path: Routes.signUp,
      builder: (context, state) => const CredentialsPage(isNewAccount: true),
    ),
    GoRoute(
      path: Routes.signIn,
      builder: (context, state) => const CredentialsPage(isNewAccount: false),
    ),
    GoRoute(
      path: Routes.today,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<TodayBloc>()..add(const TodayStarted()),
        child: const TodayPage(),
      ),
    ),
    GoRoute(
      path: Routes.settings,
      builder: (context, state) => const SettingsPage(),
    ),
  ],
);
