import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';
import 'package:mismetas/features/auth/presentation/credentials_page.dart';
import 'package:mismetas/features/auth/presentation/other_owner_page.dart';
import 'package:mismetas/features/auth/presentation/recover_cubit.dart';
import 'package:mismetas/features/auth/presentation/recover_page.dart';
import 'package:mismetas/features/auth/presentation/welcome_page.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/coach/presentation/ideas_page.dart';
import 'package:mismetas/features/companion/presentation/chat_cubit.dart';
import 'package:mismetas/features/companion/presentation/chat_page.dart';
import 'package:mismetas/features/companion/presentation/consent.dart';
import 'package:mismetas/features/companion/presentation/day_order_cubit.dart';
import 'package:mismetas/features/companion/presentation/order_cubit.dart';
import 'package:mismetas/features/companion/presentation/order_page.dart';
import 'package:mismetas/features/companion/presentation/week_cubit.dart';
import 'package:mismetas/features/companion/presentation/week_page.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/areas_page.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_page.dart';
import 'package:mismetas/features/goals/presentation/goal_form_bloc.dart';
import 'package:mismetas/features/goals/presentation/goal_form_page.dart';
import 'package:mismetas/features/goals/presentation/goal_list_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_list_page.dart';
import 'package:mismetas/features/goals/presentation/templates_page.dart';
import 'package:mismetas/features/goals/presentation/trash_cubit.dart';
import 'package:mismetas/features/goals/presentation/trash_page.dart';
import 'package:mismetas/features/journal/presentation/day_note_cubit.dart';
import 'package:mismetas/features/journal/presentation/day_note_page.dart';
import 'package:mismetas/features/journal/presentation/journal_cubit.dart';
import 'package:mismetas/features/journal/presentation/letter_page.dart';
import 'package:mismetas/features/journal/presentation/memories_cubit.dart';
import 'package:mismetas/features/journal/presentation/memories_page.dart';
import 'package:mismetas/features/journal/presentation/write_letter_page.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/presentation/month_cubit.dart';
import 'package:mismetas/features/month/presentation/month_page.dart';
import 'package:mismetas/features/month/presentation/review_cubit.dart';
import 'package:mismetas/features/month/presentation/review_page.dart';
import 'package:mismetas/features/month/presentation/year_cubit.dart';
import 'package:mismetas/features/month/presentation/year_page.dart';
import 'package:mismetas/features/onboarding/presentation/guide_cubit.dart';
import 'package:mismetas/features/planner/presentation/date_form_page.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/project_done_page.dart';
import 'package:mismetas/features/planner/presentation/project_form_page.dart';
import 'package:mismetas/features/planner/presentation/project_page.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_cubit.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_page.dart';
import 'package:mismetas/features/progress/presentation/celebration_page.dart';
import 'package:mismetas/features/progress/presentation/plant_page.dart';
import 'package:mismetas/features/reminders/presentation/reminders_page.dart';
import 'package:mismetas/features/settings/presentation/goal_limit_cubit.dart';
import 'package:mismetas/features/settings/presentation/pause_all_cubit.dart';
import 'package:mismetas/features/settings/presentation/settings_page.dart';
import 'package:mismetas/features/timer/presentation/focus_page.dart';
import 'package:mismetas/features/timer/presentation/focus_sound_cubit.dart';
import 'package:mismetas/features/today/presentation/offer_cubit.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

abstract final class Routes {
  static const loading = '/cargando';
  static const welcome = '/bienvenida';
  static const signUp = '/bienvenida/crear-cuenta';
  static const signIn = '/bienvenida/iniciar-sesion';
  static const recover = '/bienvenida/recuperar';
  static const otherOwner = '/otra-cuenta';
  static const today = '/';
  static const month = '/mes';
  static const plant = '/planta';
  static const celebration = '/celebracion';
  static const settings = '/ajustes';
  static const reminders = '/ajustes/avisos';
  static const areas = '/ajustes/areas';
  static const trash = '/ajustes/borradas';
  static const focus = '/enfoque';
  static const goalList = '/metas';
  static const ideas = '/ideas';
  static const sol = '/sol';
  static const week = '/sol/semana';
  static const order = '/sol/orden';
  static const newDate = '/fechas/nueva';
  static String editDate(String id) => '/fechas/$id';
  static const tomorrow = '/maniana';
  static String review(Month month) => '/mes/${month.dayAt(1)}';
  static String year(int year) => '/anual/$year';
  static const memories = '/recuerdos';
  static const writeLetter = '/recuerdos/escribir';
  static String letter(String id) => '/recuerdos/cartas/$id';
  static String day(LocalDate date) => '/dia/$date';
  static const newProject = '/planes/nueva';
  static String project(String id) => '/planes/$id';
  static String editProject(String id) => '/planes/$id/editar';
  static String projectDone(String id) => '/planes/$id/lograda';
  static const newGoal = '/metas/nueva';
  static const templates = '/metas/plantillas';
  static String goal(String id) => '/metas/$id';
  static String editGoal(String id) => '/metas/$id/editar';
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
    OtherOwner() => location == Routes.otherOwner ? null : Routes.otherOwner,
    SignedIn() =>
      location.startsWith(Routes.welcome) ||
              location == Routes.loading ||
              location == Routes.otherOwner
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
      path: Routes.recover,
      builder: (context, state) => BlocProvider(
        create: (_) => RecoverCubit(getIt()),
        child: RecoverPage(email: state.extra as String? ?? ''),
      ),
    ),
    GoRoute(
      path: Routes.otherOwner,
      builder: (context, state) => const OtherOwnerPage(),
    ),
    GoRoute(
      path: Routes.today,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => getIt<TodayBloc>()..add(const TodayStarted()),
          ),
          BlocProvider(create: (_) => getIt<GuideCubit>()),
          BlocProvider(create: (_) => DayOrderCubit(getIt())),
          BlocProvider(create: (_) => PlannerCubit(getIt())),
          BlocProvider(create: (_) => JournalCubit(getIt())),
          BlocProvider(create: (_) => OfferCubit(getIt(), getIt(), getIt())),
        ],
        child: const TodayPage(),
      ),
    ),
    GoRoute(
      path: Routes.month,
      // Las dos pestañas están al mismo nivel: aparece en el mismo sitio.
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => MonthCubit(getIt(), getIt())),
            // Solo se usa al agregar una tarea con «+».
            BlocProvider(create: (_) => PlannerCubit(getIt())),
            BlocProvider(create: (_) => JournalCubit(getIt())),
          ],
          child: const MonthPage(),
        ),
      ),
    ),
    GoRoute(
      path: Routes.focus,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<FocusSoundCubit>(),
        child: const FocusPage(),
      ),
    ),
    GoRoute(path: Routes.plant, builder: (context, state) => const PlantPage()),
    GoRoute(
      path: Routes.celebration,
      builder: (context, state) => const CelebrationPage(),
    ),
    GoRoute(
      path: Routes.ideas,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<CoachBloc>(),
        child: const IdeasPage(),
      ),
    ),
    GoRoute(
      path: Routes.sol,
      builder: (context, state) => ConsentGate(
        builder: (_) => BlocProvider(
          create: (_) => ChatCubit(getIt()),
          child: const ChatPage(),
        ),
      ),
    ),
    GoRoute(
      path: Routes.week,
      builder: (context, state) => ConsentGate(
        builder: (_) => BlocProvider(
          create: (_) => WeekCubit(getIt()),
          child: const WeekPage(),
        ),
      ),
    ),
    GoRoute(
      path: Routes.order,
      builder: (context, state) => ConsentGate(
        builder: (_) => BlocProvider(
          create: (_) => OrderCubit(getIt()),
          child: const OrderPage(),
        ),
      ),
    ),
    GoRoute(
      path: Routes.goalList,
      builder: (context, state) => BlocProvider(
        create: (_) => GoalListCubit(getIt(), getIt()),
        child: _planner(const GoalListPage()),
      ),
    ),
    GoRoute(
      path: Routes.newDate,
      builder: (context, state) => _planner(const DateFormPage()),
    ),
    GoRoute(
      path: Routes.editDate(':id'),
      builder: (context, state) =>
          _planner(DateFormPage(id: state.pathParameters['id'])),
    ),
    GoRoute(
      path: Routes.tomorrow,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => TomorrowCubit(getIt(), getIt())),
          BlocProvider(create: (_) => PlannerCubit(getIt())),
        ],
        child: const TomorrowPage(),
      ),
    ),
    GoRoute(
      path: '/mes/:mes',
      builder: (context, state) => BlocProvider(
        create: (_) => ReviewCubit(
          getIt(),
          getIt(),
          Month.of(LocalDate.parse(state.pathParameters['mes']!)),
        ),
        child: const ReviewPage(),
      ),
    ),
    GoRoute(
      path: '/anual/:numero',
      builder: (context, state) => BlocProvider(
        create: (_) => YearCubit(
          getIt(),
          getIt(),
          getIt(),
          int.parse(state.pathParameters['numero']!),
        ),
        child: const YearPage(),
      ),
    ),
    GoRoute(
      path: Routes.memories,
      builder: (context, state) => _memories(const MemoriesPage()),
    ),
    GoRoute(
      path: Routes.writeLetter,
      builder: (context, state) => _memories(const WriteLetterPage()),
    ),
    GoRoute(
      path: Routes.letter(':id'),
      builder: (context, state) =>
          _memories(LetterPage(state.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/dia/:fecha',
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => DayNoteCubit(
              getIt(),
              LocalDate.parse(state.pathParameters['fecha']!),
            ),
          ),
          BlocProvider(create: (_) => PlannerCubit(getIt())),
        ],
        child: DayNotePage(canPrepareTomorrow: state.extra == true),
      ),
    ),
    GoRoute(
      path: Routes.newProject,
      builder: (context, state) => _planner(const ProjectFormPage()),
    ),
    GoRoute(
      path: Routes.project(':id'),
      builder: (context, state) =>
          _planner(ProjectPage(state.pathParameters['id']!)),
    ),
    GoRoute(
      path: Routes.editProject(':id'),
      builder: (context, state) =>
          _planner(ProjectFormPage(id: state.pathParameters['id'])),
    ),
    GoRoute(
      path: Routes.projectDone(':id'),
      builder: (context, state) =>
          _planner(ProjectDonePage(state.pathParameters['id']!)),
    ),
    GoRoute(
      path: Routes.newGoal,
      builder: (context, state) => _goalForm(
        null,
        proposal: switch (state.extra) {
          final GoalDraft draft => draft,
          _ => const GoalDraft(text: ''),
        },
      ),
    ),
    GoRoute(
      path: Routes.templates,
      builder: (context, state) => BlocProvider(
        create: (_) => AreasCubit(getIt(), getIt()),
        child: const TemplatesPage(),
      ),
    ),
    GoRoute(
      path: Routes.goal(':id'),
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                GoalDetailCubit(getIt(), state.pathParameters['id']!),
          ),
          BlocProvider(create: (_) => AreasCubit(getIt(), getIt())),
        ],
        child: const GoalDetailPage(),
      ),
    ),
    GoRoute(
      path: Routes.editGoal(':id'),
      builder: (context, state) => _goalForm(state.pathParameters['id']),
    ),
    GoRoute(
      path: Routes.areas,
      builder: (context, state) => BlocProvider(
        create: (_) => AreasCubit(getIt(), getIt()),
        child: const AreasPage(),
      ),
    ),
    GoRoute(
      path: Routes.trash,
      builder: (context, state) => BlocProvider(
        create: (_) => TrashCubit(getIt()),
        child: const TrashPage(),
      ),
    ),
    GoRoute(
      path: Routes.reminders,
      builder: (context, state) => const RemindersPage(),
    ),
    GoRoute(
      path: Routes.settings,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AreasCubit(getIt(), getIt())),
          BlocProvider(create: (_) => PauseAllCubit(getIt())),
          BlocProvider(create: (_) => GoalLimitCubit(getIt())),
        ],
        child: const SettingsPage(),
      ),
    ),
  ],
);

Widget _memories(Widget child) =>
    BlocProvider(create: (_) => MemoriesCubit(getIt(), getIt()), child: child);

Widget _planner(Widget child) => MultiBlocProvider(
  providers: [
    BlocProvider(create: (_) => PlannerCubit(getIt())),
    BlocProvider(create: (_) => AreasCubit(getIt(), getIt())),
  ],
  child: child,
);

Widget _goalForm(
  String? id, {
  GoalDraft proposal = const GoalDraft(text: ''),
}) => MultiBlocProvider(
  providers: [
    BlocProvider(
      create: (_) => GoalFormBloc(
        getIt(),
        getIt(),
        id,
        proposal: proposal,
        limits: getIt(),
      )..add(const GoalFormStarted()),
    ),
    BlocProvider(create: (_) => AreasCubit(getIt(), getIt())),
  ],
  child: GoalFormPage(isNew: id == null),
);
