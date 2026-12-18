import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/assistance/repositories/assistance_repository.dart';
import 'features/assistance/services/assistance_service.dart';
import 'features/attempts/providers/activity_provider.dart';
import 'features/attempts/repositories/attempt_repository.dart';
import 'features/attempts/services/attempt_service.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/services/auth_storage.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/groups/providers/groups_provider.dart';
import 'features/groups/repositories/group_repository.dart';
import 'features/groups/services/group_service.dart';
import 'features/live/providers/live_provider.dart';
import 'features/live/repositories/live_repository.dart';
import 'features/live/services/live_service.dart';
import 'features/quizzes/providers/library_provider.dart';
import 'features/quizzes/providers/studio_provider.dart';
import 'features/quizzes/repositories/quiz_repository.dart';
import 'features/quizzes/services/quiz_service.dart';
import 'features/welcome/screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuizoraApp());
}

class QuizoraApp extends StatefulWidget {
  const QuizoraApp({
    super.key,
    this.apiClient,
    this.shareCode,
    this.authStorage,
  });

  final ApiClient? apiClient;
  final String? shareCode;
  final AuthStorage? authStorage;

  @override
  State<QuizoraApp> createState() => _QuizoraAppState();
}

class _QuizoraAppState extends State<QuizoraApp> {
  late final ApiClient _apiClient = widget.apiClient ?? ApiClient();
  late final bool _ownsApiClient = widget.apiClient == null;

  late final AuthRepository _authRepository = AuthRepository(
    AuthService(_apiClient),
  );
  late final QuizRepository _quizRepository = QuizRepository(
    QuizService(_apiClient),
  );
  late final AttemptRepository _attemptRepository = AttemptRepository(
    AttemptService(_apiClient),
  );
  late final GroupRepository _groupRepository = GroupRepository(
    GroupService(_apiClient),
  );
  late final LiveRepository _liveRepository = LiveRepository(
    LiveService(_apiClient),
  );
  late final AssistanceRepository _assistanceRepository = AssistanceRepository(
    AssistanceService(_apiClient),
  );

  late final AuthStorage _authStorage =
      widget.authStorage ??
      (widget.apiClient == null ? AuthStorage() : AuthStorage.inMemory());

  late final AuthProvider _authProvider = AuthProvider(
    apiClient: _apiClient,
    repository: _authRepository,
    storage: _authStorage,
  );
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    _apiClient.onUnauthorized = _authProvider.handleUnauthorized;
    unawaited(_authProvider.restoreSession());
  }

  GoRouter _ensureRouter(String? initialShareCode) =>
      _router ??= createAppRouter(
        authProvider: _authProvider,
        initialShareCode: initialShareCode,
      );

  @override
  void dispose() {
    if (_apiClient.onUnauthorized == _authProvider.handleUnauthorized) {
      _apiClient.onUnauthorized = null;
    }
    _router?.dispose();
    _authProvider.dispose();
    if (_ownsApiClient) {
      _apiClient.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initialShareCode =
        widget.shareCode ?? Uri.base.queryParameters['quiz'];
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _apiClient),
        Provider<AuthRepository>.value(value: _authRepository),
        Provider<QuizRepository>.value(value: _quizRepository),
        Provider<AttemptRepository>.value(value: _attemptRepository),
        Provider<GroupRepository>.value(value: _groupRepository),
        Provider<LiveRepository>.value(value: _liveRepository),
        Provider<AssistanceRepository>.value(value: _assistanceRepository),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(
            quizRepository: _quizRepository,
            attemptRepository: _attemptRepository,
            liveRepository: _liveRepository,
          ),
        ),
        ChangeNotifierProvider<LibraryProvider>(
          create: (_) => LibraryProvider(
            _quizRepository,
            initialShareCode: initialShareCode,
          ),
        ),
        ChangeNotifierProvider<StudioProvider>(
          create: (_) => StudioProvider(
            quizRepository: _quizRepository,
            attemptRepository: _attemptRepository,
          ),
        ),
        ChangeNotifierProvider<ActivityProvider>(
          create: (_) => ActivityProvider(_attemptRepository),
        ),
        ChangeNotifierProvider<GroupsProvider>(
          create: (_) => GroupsProvider(_groupRepository),
        ),
        ChangeNotifierProvider<LiveRoomsProvider>(
          create: (_) => LiveRoomsProvider(_liveRepository),
        ),
      ],
      child: Selector<AuthProvider, bool>(
        selector: (_, auth) => auth.isRestoring,
        builder: (context, isRestoring, _) {
          if (isRestoring) {
            return MaterialApp(
              title: 'Quizora',
              debugShowCheckedModeBanner: false,
              theme: quizoraTheme(),
              home: const QuizoraSplashScreen(),
            );
          }
          return MaterialApp.router(
            title: 'Quizora',
            debugShowCheckedModeBanner: false,
            theme: quizoraTheme(),
            routerConfig: _ensureRouter(initialShareCode),
          );
        },
      ),
    );
  }
}
