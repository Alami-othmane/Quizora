import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistance/screens/assistance_screen.dart';
import '../../features/attempts/screens/activity_screen.dart';
import '../../features/attempts/screens/attempt_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/auth_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/groups/models/group_models.dart';
import '../../features/groups/screens/group_detail_screen.dart';
import '../../features/groups/screens/groups_screen.dart';
import '../../features/live/screens/live_room_screen.dart';
import '../../features/live/screens/live_rooms_screen.dart';
import '../../features/quizzes/models/quiz_models.dart';
import '../../features/quizzes/screens/ai_quiz_generator_screen.dart';
import '../../features/quizzes/screens/library_screen.dart';
import '../../features/quizzes/screens/quiz_editor_screen.dart';
import '../../features/quizzes/screens/studio_screen.dart';
import '../../features/welcome/screens/welcome_screen.dart';
import 'app_routes.dart';
import 'workspace_shell.dart';

GoRouter createAppRouter({
  required AuthProvider authProvider,
  String? initialShareCode,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

  final initialLocation =
      initialShareCode != null && initialShareCode.isNotEmpty
      ? Uri(
          path: AppRoutes.libraryPath,
          queryParameters: {'quiz': initialShareCode},
        ).toString()
      : authProvider.isAuthenticated
      ? AppRoutes.homePath
      : AppRoutes.welcomePath;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: authProvider,
    redirect: (context, state) {
      final path = state.uri.path;
      final quizCode = state.uri.queryParameters['quiz'];

      if (path == AppRoutes.homePath &&
          quizCode != null &&
          quizCode.isNotEmpty) {
        return Uri(
          path: AppRoutes.libraryPath,
          queryParameters: {'quiz': quizCode},
        ).toString();
      }

      final isAuthenticated = authProvider.isAuthenticated;

      if (path == AppRoutes.welcomePath) {
        return isAuthenticated ? AppRoutes.homePath : null;
      }

      if (path == AppRoutes.homePath && !isAuthenticated) {
        return AppRoutes.welcomePath;
      }

      if (path == AppRoutes.authPath) {
        final next = state.uri.queryParameters['next'];
        if (isAuthenticated && next != null && next.isNotEmpty) {
          return next;
        }
        return null;
      }

      const authRequiredPrefixes = [
        AppRoutes.livePath,
        AppRoutes.activityPath,
        AppRoutes.studioPath,
        AppRoutes.attemptPath,
        AppRoutes.groupsPath,
      ];
      final requiresAuth = authRequiredPrefixes.any(
        (prefix) => path == prefix || path.startsWith('$prefix/'),
      );
      if (requiresAuth && !isAuthenticated) {
        return Uri(
          path: AppRoutes.authPath,
          queryParameters: {'next': state.uri.toString()},
        ).toString();
      }

      if ((path == AppRoutes.studioPath ||
              path.startsWith('${AppRoutes.studioPath}/')) &&
          !authProvider.canAuthor) {
        return AppRoutes.homePath;
      }

      if ((path == AppRoutes.groupsPath ||
              path.startsWith('${AppRoutes.groupsPath}/')) &&
          !authProvider.isTeacher) {
        return AppRoutes.homePath;
      }

      return null;
    },
    routes: [
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.welcomePath,
        name: AppRoutes.welcome,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const WelcomeScreen(),
        ),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) =>
            WorkspaceShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.homePath,
            name: AppRoutes.home,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const DashboardScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.libraryPath,
            name: AppRoutes.library,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: LibraryScreen(
                shareCode: state.uri.queryParameters['quiz'],
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.livePath,
            name: AppRoutes.live,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const LiveRoomsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.activityPath,
            name: AppRoutes.activity,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const ActivityScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.studioPath,
            name: AppRoutes.studio,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const StudioScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.authPath,
        name: AppRoutes.auth,
        builder: (context, state) => AuthScreen(
          redirectTo: state.uri.queryParameters['next'],
          initialRegister: state.uri.queryParameters['mode'] == 'register',
          popOnSuccess: state.uri.queryParameters['return'] == 'true',
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.attemptPath,
        name: AppRoutes.attempt,
        redirect: (context, state) =>
            state.extra is AttemptRouteArgs ? null : AppRoutes.activityPath,
        builder: (context, state) {
          final args = state.extra! as AttemptRouteArgs;
          return AttemptScreen(initial: args.initial, review: args.review);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.liveRoomPath,
        name: AppRoutes.liveRoom,
        redirect: (context, state) =>
            state.extra is LiveRoomRouteArgs ? null : AppRoutes.livePath,
        builder: (context, state) {
          final args = state.extra! as LiveRoomRouteArgs;
          return LiveRoomScreen(
            initial: args.initial,
            demonstration: args.demonstration,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.aiQuizPath,
        name: AppRoutes.aiQuiz,
        builder: (context, state) => const AiQuizGeneratorScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.editorPath,
        name: AppRoutes.editor,
        builder: (context, state) => switch (state.extra) {
          final QuizDraft draft => QuizEditorScreen(draft: draft),
          final QuizContent content => QuizEditorScreen(
            initialContent: content,
          ),
          _ => const QuizEditorScreen(),
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.assistancePath,
        name: AppRoutes.assistance,
        redirect: (context, state) =>
            state.extra is QuizDraft ? null : AppRoutes.studioPath,
        builder: (context, state) =>
            AssistanceScreen(draft: state.extra! as QuizDraft),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.groupsPath,
        name: AppRoutes.groups,
        builder: (context, state) => const GroupsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.groupDetailPath,
        name: AppRoutes.groupDetail,
        redirect: (context, state) =>
            state.extra is StudyGroup ? null : AppRoutes.groupsPath,
        builder: (context, state) =>
            GroupDetailScreen(initial: state.extra! as StudyGroup),
      ),
    ],
  );
}
