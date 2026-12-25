import 'package:go_router/go_router.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

abstract final class Routes {
  static const today = '/';
}

GoRouter buildRouter() => GoRouter(
  initialLocation: Routes.today,
  routes: [
    GoRoute(path: Routes.today, builder: (context, state) => const TodayPage()),
  ],
);
