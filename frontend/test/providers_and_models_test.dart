import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:quizora/core/constants/enums.dart';
import 'package:quizora/core/network/api_client.dart';
import 'package:quizora/core/theme/app_theme.dart';
import 'package:quizora/features/assistance/models/assistance_models.dart';
import 'package:quizora/features/attempts/models/attempt_models.dart';
import 'package:quizora/features/attempts/repositories/attempt_repository.dart';
import 'package:quizora/features/attempts/services/attempt_service.dart';
import 'package:quizora/features/auth/models/auth_models.dart';
import 'package:quizora/features/auth/providers/auth_provider.dart';
import 'package:quizora/features/auth/repositories/auth_repository.dart';
import 'package:quizora/features/auth/services/auth_service.dart';
import 'package:quizora/features/auth/services/auth_storage.dart';
import 'package:quizora/features/dashboard/providers/dashboard_provider.dart';
import 'package:quizora/features/live/models/live_models.dart';
import 'package:quizora/features/live/providers/live_provider.dart';
import 'package:quizora/features/live/repositories/live_repository.dart';
import 'package:quizora/features/live/screens/live_room_screen.dart';
import 'package:quizora/features/live/services/live_service.dart';
import 'package:quizora/features/live/services/live_socket_service.dart';
import 'package:quizora/features/live/services/live_sound_service.dart';
import 'package:quizora/features/quizzes/models/quiz_models.dart';
import 'package:quizora/features/quizzes/providers/library_provider.dart';
import 'package:quizora/features/quizzes/providers/studio_provider.dart';
import 'package:quizora/features/quizzes/repositories/quiz_repository.dart';
import 'package:quizora/features/quizzes/screens/studio_screen.dart';
import 'package:quizora/features/quizzes/services/quiz_service.dart';
import 'package:quizora/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _SilentSocket extends Fake implements WebSocketChannel {
  final _ready = Completer<void>();
  final _stream = StreamController<String>.broadcast();
  @override
  Future<void> get ready => _ready.future;
  @override
  Stream<String> get stream => _stream.stream;
  @override
  WebSocketSink get sink => _SilentSink();
  void dispose() => unawaited(_stream.close());
}

class _SilentSink extends Fake implements WebSocketSink {
  @override
  void add(dynamic data) {}
  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}
}

class _SilentLiveApiClient extends ApiClient {
  _SilentLiveApiClient({required super.origin, required super.client});
  final _SilentSocket socket = _SilentSocket();
  @override
  WebSocketChannel connectLiveSocket() => socket;
  @override
  void close() {
    socket.dispose();
    super.close();
  }
}

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('Models JSON serialization', () {
    test('AttemptResponse omits null text for MCQ submissions', () {
      const mcqResponse = AttemptResponse(choices: [0, 2]);
      expect(mcqResponse.toJson(), {
        'choices': [0, 2],
      });
      expect(mcqResponse.toJson().containsKey('text'), isFalse);

      const openResponse = AttemptResponse(choices: [], text: 'Ma réponse');
      expect(openResponse.toJson(), {'choices': [], 'text': 'Ma réponse'});
    });

    test('QuestionModel round-trips enums and omits null index', () {
      const model = QuestionModel(
        prompt: '2 + 2 = ?',
        type: QuestionType.mcq,
        points: 2,
        choices: ['4', '5'],
        correct: [0],
      );
      final encoded = model.toJson();
      expect(encoded.containsKey('index'), isFalse);
      expect(encoded['type'], 'MCQ');

      final decoded = QuestionModel.fromJson(encoded);
      expect(decoded.prompt, '2 + 2 = ?');
      expect(decoded.type, QuestionType.mcq);
      expect(decoded.correct, [0]);
    });

    test('LiveRoom deserializes state enum and leaderboard', () {
      final room = LiveRoom.fromJson({
        'id': 'r1',
        'hostId': 'h1',
        'title': 'Défi',
        'code': 'XYZ',
        'state': 'ACTIVE',
        'revision': 4,
        'leaderboard': [
          {
            'participantId': 'u1',
            'name': 'Sara',
            'rank': 1,
            'score': 100,
            'lastPoints': 50,
          },
        ],
      });
      expect(room.state, LiveRoomState.active);
      expect(room.leaderboard.single.name, 'Sara');
      expect(room.leaderboard.single.lastPoints, 50);
    });

    test('UserProfile detects demo accounts and roles', () {
      final teacher = UserProfile.fromJson({
        'id': '1',
        'name': 'Prof',
        'email': 'enseignant@demo.quizora.test',
        'role': 'TEACHER',
      });
      expect(teacher.role, UserRole.teacher);
      expect(teacher.role.canAuthor, isTrue);
      expect(teacher.role.isTeacher, isTrue);
      expect(teacher.isDemoAccount, isTrue);
    });

    test('GenerateQuizRequest serializes topic, count, and questionType', () {
      const request = GenerateQuizRequest(
        topic: 'Photosynthèse',
        count: 5,
        questionType: AiQuestionTypeMode.open,
        difficulty: QuizDifficulty.medium,
        language: 'fr',
      );
      expect(request.toJson(), {
        'topic': 'Photosynthèse',
        'count': 5,
        'questionType': 'OPEN',
        'difficulty': 'MEDIUM',
        'language': 'fr',
      });
    });
  });

  group('Providers', () {
    test('AuthProvider manages login, profile update, and logout', () async {
      final api = ApiClient(
        origin: Uri.parse('https://quizora.test'),
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return _json({
              'token': 'jwt-123',
              'profile': {
                'id': 'u1',
                'name': 'Lina',
                'email': 'lina@test.com',
                'role': 'CREATOR',
              },
            });
          }
          if (request.url.path == '/api/profile' && request.method == 'PUT') {
            return _json({
              'id': 'u1',
              'name': 'Lina M.',
              'email': 'lina@test.com',
              'role': 'CREATOR',
            });
          }
          return _json({'detail': 'Erreur'}, 400);
        }),
      );
      addTearDown(api.close);

      final storage = AuthStorage.inMemory();
      final auth = AuthProvider(
        apiClient: api,
        repository: AuthRepository(AuthService(api)),
        storage: storage,
      );
      expect(auth.isAuthenticated, isFalse);

      final ok = await auth.login(email: 'lina@test.com', password: 'secret');
      expect(ok, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.canAuthor, isTrue);
      expect(auth.isTeacher, isFalse);
      expect(api.token, 'jwt-123');
      expect((await storage.read())?.token, 'jwt-123');

      await auth.updateProfileName('Lina M.');
      expect(auth.profile?.name, 'Lina M.');
      expect((await storage.read())?.profile?.name, 'Lina M.');

      auth.logout();
      expect(auth.isAuthenticated, isFalse);
      expect(api.token, isNull);
      expect(await storage.read(), isNull);
    });

    test(
      'AuthStorage persists and clears session via SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = AuthStorage();
        expect(await storage.read(), isNull);

        const session = AuthSession(
          token: 'persisted-jwt',
          profile: UserProfile(
            id: 'u9',
            name: 'Samira',
            email: 'samira@test.com',
            role: UserRole.teacher,
          ),
        );
        await storage.write(session);

        final restored = await storage.read();
        expect(restored?.token, 'persisted-jwt');
        expect(restored?.profile?.name, 'Samira');
        expect(restored?.profile?.role, UserRole.teacher);

        await storage.clear();
        expect(await storage.read(), isNull);
      },
    );

    test('DashboardProvider computes metrics and resets on logout', () async {
      final api = ApiClient(
        origin: Uri.parse('https://quizora.test'),
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/library':
              return _json([]);
            case '/api/attempts':
              return _json([
                {
                  'id': 'a1',
                  'title': 'Quiz 1',
                  'status': 'COMPLETED',
                  'score': 3,
                  'maxScore': 4,
                },
                {
                  'id': 'a2',
                  'title': 'Quiz 2',
                  'status': 'PENDING_REVIEW',
                  'score': null,
                  'maxScore': 5,
                },
              ]);
            case '/api/live':
              return _json([
                {'id': 'room-1', 'title': 'Finale', 'state': 'FINISHED'},
              ]);
            case '/api/live/room-1':
              return _json({
                'id': 'room-1',
                'title': 'Finale',
                'state': 'FINISHED',
                'leaderboard': [
                  {
                    'participantId': 'u1',
                    'name': 'Lina',
                    'rank': 1,
                    'score': 200,
                  },
                ],
              });
            default:
              return _json([], 404);
          }
        }),
      );
      addTearDown(api.close);

      final dashboard = DashboardProvider(
        quizRepository: QuizRepository(QuizService(api)),
        attemptRepository: AttemptRepository(AttemptService(api)),
        liveRepository: LiveRepository(LiveService(api)),
      );
      await dashboard.ensureLoaded('u1');
      expect(dashboard.completedAttemptsCount, 1);
      expect(dashboard.globalSuccessRatePercent, 75);
      expect(dashboard.rooms.length, 1);
      expect(dashboard.recentLeaderboard.single.name, 'Lina');

      await dashboard.syncUser(null);
      expect(dashboard.attempts, isEmpty);
      expect(dashboard.rooms, isEmpty);
      expect(dashboard.recentLeaderboard, isEmpty);
    });

    test(
      'LibraryProvider handles filter changes and share code mode',
      () async {
        final requestedPaths = <String>[];
        final api = _SilentLiveApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            requestedPaths.add(request.url.toString());
            if (request.url.path == '/api/library/share/ABC') {
              return _json({
                'id': 'q-shared',
                'title': 'Privé',
                'description': '',
                'subject': 'Science',
                'difficulty': 'HARD',
                'durationSeconds': 60,
                'maxAttempts': 1,
                'questionCount': 2,
              });
            }
            return _json([]);
          }),
        );
        addTearDown(api.close);

        final library = LibraryProvider(QuizRepository(QuizService(api)));
        await library.setDifficulty(QuizDifficulty.hard);
        expect(requestedPaths.last, contains('difficulty=HARD'));

        await library.openSharedCode('ABC');
        expect(library.sharedCode, 'ABC');
        expect(library.quizzes.single.id, 'q-shared');

        await library.clearSharedCode();
        expect(library.sharedCode, isNull);
      },
    );
  });

  group('GoRouter authentication and role guards', () {
    testWidgets(
      'keeps unauthenticated users on WelcomeScreen and redirects to Participant dashboard after login',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1260, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final api = _SilentLiveApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            if (request.url.path == '/api/auth/login') {
              return _json({
                'token': 'tok',
                'profile': {'id': 'p1', 'name': 'Alex', 'role': 'PARTICIPANT'},
              });
            }
            return _json([]);
          }),
        );
        addTearDown(api.close);

        await tester.pumpWidget(QuizoraApp(apiClient: api));
        await tester.pumpAndSettle();

        // Unauthenticated users see WelcomeScreen, never the Dashboard
        expect(
          find.text('Apprenez, révisez et jouez en direct.'),
          findsOneWidget,
        );
        expect(find.text('Quiz terminés'), findsNothing);

        await tester.tap(find.text('Se connecter'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'alex@test.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'password123');
        await tester.tap(find.text('Se connecter'));
        await tester.pumpAndSettle();

        // Lands on personalized Participant Dashboard
        expect(find.text('Bonjour, Alex'), findsOneWidget);
        expect(find.text('Rejoindre un direct'), findsOneWidget);
        expect(find.text('Studio'), findsNothing);
        expect(find.text('Mes groupes'), findsNothing);
      },
    );

    testWidgets(
      'adapts dashboard actions and navigation for Teacher role and returns to Welcome on sign out',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1260, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final api = _SilentLiveApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            if (request.url.path == '/api/auth/login') {
              return _json({
                'token': 'tok-teacher',
                'profile': {'id': 't1', 'name': 'Nadia', 'role': 'TEACHER'},
              });
            }
            return _json([]);
          }),
        );
        addTearDown(api.close);

        await tester.pumpWidget(QuizoraApp(apiClient: api));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Se connecter'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'nadia@test.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'password123');
        await tester.tap(find.text('Se connecter'));
        await tester.pumpAndSettle();

        expect(find.text('Bonjour, Nadia'), findsOneWidget);
        expect(find.text('Créer un quiz'), findsWidgets);
        expect(find.text('Mes groupes'), findsOneWidget);
        expect(find.text('Studio'), findsOneWidget);

        // Sign out returns to WelcomeScreen
        await tester.tap(find.byTooltip('Mon compte'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Déconnexion'));
        await tester.pumpAndSettle();

        expect(
          find.text('Apprenez, révisez et jouez en direct.'),
          findsOneWidget,
        );
        expect(find.text('Bonjour, Nadia'), findsNothing);
      },
    );

    testWidgets(
      'restores persisted session on app restart and clears expired tokens',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final storage = AuthStorage.inMemory(
          initial: const StoredSession(
            token: 'saved-jwt',
            profile: UserProfile(
              id: 'u1',
              name: 'Lina',
              role: UserRole.participant,
            ),
          ),
        );

        final validApi = ApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            if (request.url.path == '/api/profile') {
              expect(request.headers['authorization'], 'Bearer saved-jwt');
              return _json({
                'id': 'u1',
                'name': 'Lina Restored',
                'email': 'lina@test.com',
                'role': 'PARTICIPANT',
              });
            }
            return _json([]);
          }),
        );
        addTearDown(validApi.close);

        await tester.pumpWidget(
          QuizoraApp(
            key: const ValueKey('valid-restore'),
            apiClient: validApi,
            authStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bonjour, Lina Restored'), findsOneWidget);
        expect(
          find.text('Apprenez, révisez et jouez en direct.'),
          findsNothing,
        );

        // Now simulate reopening with an expired token (401 from /api/profile)
        final expiredApi = ApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            if (request.url.path == '/api/profile') {
              return _json({'detail': 'Token expiré'}, 401);
            }
            return _json([]);
          }),
        );
        addTearDown(expiredApi.close);

        await tester.pumpWidget(
          QuizoraApp(
            key: const ValueKey('expired-restore'),
            apiClient: expiredApi,
            authStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Apprenez, révisez et jouez en direct.'),
          findsOneWidget,
        );
        expect(await storage.read(), isNull);
      },
    );

    testWidgets(
      'lets creator choose AI quiz generation from dashboard and opens pre-filled editor',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        JsonMap? capturedAiBody;
        final storage = AuthStorage.inMemory(
          initial: const StoredSession(
            token: 'creator-jwt',
            profile: UserProfile(
              id: 'c1',
              name: 'Karim',
              role: UserRole.creator,
            ),
          ),
        );
        final api = _SilentLiveApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            if (request.url.path == '/api/profile') {
              return _json({
                'id': 'c1',
                'name': 'Karim',
                'email': 'karim@test.com',
                'role': 'CREATOR',
              });
            }
            if (request.url.path == '/api/assistance/ai/quiz' &&
                request.method == 'POST') {
              capturedAiBody = jsonDecode(request.body) as JsonMap;
              return _json({
                'title': 'Les bases de Flutter',
                'subject': 'Développement mobile',
                'description': 'Quiz généré automatiquement.',
                'difficulty': 'HARD',
                'visibility': 'PUBLIC',
                'durationSeconds': 180,
                'maxAttempts': 3,
                'questions': [
                  {
                    'prompt': 'À quoi sert BuildContext ?',
                    'type': 'OPEN',
                    'choices': [],
                    'correct': [],
                    'points': 2,
                  },
                  {
                    'prompt': 'Quelle différence entre Stateless et Stateful ?',
                    'type': 'OPEN',
                    'choices': [],
                    'correct': [],
                    'points': 2,
                  },
                  {
                    'prompt': 'Expliquez le rôle du widget tree.',
                    'type': 'OPEN',
                    'choices': [],
                    'correct': [],
                    'points': 2,
                  },
                ],
              });
            }
            return _json([]);
          }),
        );
        addTearDown(api.close);

        await tester.pumpWidget(
          QuizoraApp(apiClient: api, authStorage: storage),
        );
        await tester.pumpAndSettle();

        // Tap "Créer un quiz" on Creator Dashboard -> shows AI vs Manual sheet
        await tester.tap(find.text('Créer un quiz').first);
        await tester.pumpAndSettle();
        expect(find.text('Générer avec l’IA'), findsOneWidget);
        expect(find.text('Créer manuellement'), findsOneWidget);

        // Choose AI option -> opens AiQuizGeneratorScreen
        await tester.tap(find.text('Générer avec l’IA'));
        await tester.pumpAndSettle();
        expect(find.text('Nouveau quiz IA'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('Sujet IA')),
          'Les widgets Flutter',
        );
        await tester.tap(find.text('3'));
        await tester.ensureVisible(find.text('Questions ouvertes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Questions ouvertes'));
        await tester.ensureVisible(find.text('Difficile'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Difficile'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Générer le quiz'));
        await tester.pumpAndSettle();

        expect(capturedAiBody, {
          'topic': 'Les widgets Flutter',
          'count': 3,
          'questionType': 'OPEN',
          'difficulty': 'HARD',
          'language': 'fr',
        });

        // Pre-filled editor opens with the generated quiz title & banner
        expect(find.text('Studio / Éditeur'), findsOneWidget);
        expect(find.text('Les bases de Flutter'), findsOneWidget);
        expect(find.textContaining('Quiz généré par l’IA'), findsOneWidget);
      },
    );

    testWidgets(
      'allows live room host to advance to the next question during an active round',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var nextCalls = 0;
        final now = DateTime.now();
        final api = _SilentLiveApiClient(
          origin: Uri.parse('https://quizora.test'),
          client: MockClient((request) async {
            if (request.url.path == '/api/live/room-42/next' &&
                request.method == 'POST') {
              nextCalls++;
              return _json({
                'id': 'room-42',
                'hostId': 'host-1',
                'code': 'ABCD1234',
                'title': 'Défi en direct',
                'state': 'ACTIVE',
                'questionIndex': 1,
                'totalQuestions': 2,
                'questionSeconds': 30,
                'deadline': now
                    .add(const Duration(seconds: 30))
                    .toIso8601String(),
                'serverTime': now.toIso8601String(),
                'revision': 2,
                'question': {
                  'index': 1,
                  'prompt': 'Deuxième question ?',
                  'type': 'MCQ',
                  'choices': ['Oui', 'Non'],
                  'points': 1,
                },
                'leaderboard': [
                  {
                    'participantId': 'p1',
                    'name': 'Lina',
                    'rank': 1,
                    'score': 800,
                  },
                ],
              });
            }
            return _json({});
          }),
        );
        addTearDown(api.close);

        final liveRepo = LiveRepository(LiveService(api));
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ApiClient>.value(value: api),
              Provider<LiveRepository>.value(value: liveRepo),
            ],
            child: MaterialApp(
              theme: quizoraTheme(),
              home: LiveRoomScreen(
                profileOverride: const UserProfile(id: 'host-1'),
                initial: LiveRoom(
                  id: 'room-42',
                  hostId: 'host-1',
                  code: 'ABCD1234',
                  title: 'Défi en direct',
                  state: LiveRoomState.active,
                  questionIndex: 0,
                  totalQuestions: 2,
                  questionSeconds: 30,
                  deadline: now
                      .add(const Duration(seconds: 25))
                      .toIso8601String(),
                  serverTime: now.toIso8601String(),
                  revision: 1,
                  question: const LiveQuestion(
                    prompt: 'Première question ?',
                    choices: ['A', 'B'],
                  ),
                  leaderboard: const [
                    LiveLeaderboardEntry(
                      participantId: 'p1',
                      name: 'Lina',
                      rank: 1,
                      score: 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Première question ?'), findsOneWidget);
        final nextBtn = find.text('Question suivante');
        expect(nextBtn, findsOneWidget);

        await tester.ensureVisible(nextBtn);
        await tester.pump();
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(nextCalls, 1);
        expect(find.text('Deuxième question ?'), findsOneWidget);
        expect(find.text('Afficher les résultats finaux'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    test('LiveRoomSessionProvider triggers sound effects on live transitions and deduplicates countdown ticks', () async {
      final played = <LiveSoundEffect>[];
      final api = _SilentLiveApiClient(
        origin: Uri.parse('http://localhost:8081'),
        client: MockClient((request) async {
          if (request.url.path == '/api/live/room-sfx/answers' &&
              request.method == 'POST') {
            return http.Response('', 204);
          }
          return _json({});
        }),
      );
      addTearDown(api.close);

      final repo = LiveRepository(LiveService(api));
      final session = LiveRoomSessionProvider(
        repository: repo,
        socketService: LiveSocketService(api),
        currentUserId: 'player-1',
        soundService: LiveSoundService.silent(onPlay: played.add),
        initial: const LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.lobby,
          revision: 1,
          leaderboard: [
            LiveLeaderboardEntry(
              participantId: 'player-1',
              name: 'Lina',
              rank: 1,
              score: 0,
            ),
          ],
        ),
      );
      addTearDown(session.dispose);

      // Initial open stays silent.
      expect(played, isEmpty);

      // Duplicate revision stays silent.
      session.applyUpdate(session.room, resyncClock: true);
      expect(played, isEmpty);

      // New participant joins lobby -> playerJoin.
      session.applyUpdate(
        const LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.lobby,
          revision: 2,
          leaderboard: [
            LiveLeaderboardEntry(
              participantId: 'player-1',
              name: 'Lina',
              rank: 1,
              score: 0,
            ),
            LiveLeaderboardEntry(
              participantId: 'player-2',
              name: 'Sami',
              rank: 1,
              score: 0,
            ),
          ],
        ),
      );
      expect(played, [LiveSoundEffect.playerJoin]);

      // Question 1 starts -> questionStart.
      final t0 = DateTime.utc(2026, 12, 18, 22, 0, 0);
      session.applyUpdate(
        LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.active,
          questionIndex: 0,
          totalQuestions: 2,
          questionSeconds: 10,
          serverTime: t0.toIso8601String(),
          deadline: t0.add(const Duration(seconds: 4)).toIso8601String(),
          revision: 3,
          question: const LiveQuestion(
            prompt: 'Question 1 ?',
            choices: ['A', 'B'],
          ),
          leaderboard: session.room.leaderboard,
        ),
      );
      expect(played.last, LiveSoundEffect.questionStart);

      // Choice tap + submit answer -> choiceTap, answerSubmit.
      session.toggleChoice(0);
      expect(played.last, LiveSoundEffect.choiceTap);
      await session.submitAnswer();
      expect(played.last, LiveSoundEffect.answerSubmit);

      // Once participant has answered, final 5s ticks stay silent.
      final countBeforeWait = played.length;
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(played.length, countBeforeWait);

      // ACTIVE -> REVEAL with positive points -> revealCorrect.
      session.applyUpdate(
        const LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.reveal,
          questionIndex: 0,
          totalQuestions: 2,
          revision: 4,
          leaderboard: [
            LiveLeaderboardEntry(
              participantId: 'player-1',
              name: 'Lina',
              rank: 1,
              score: 900,
              lastPoints: 900,
            ),
          ],
        ),
      );
      expect(played.last, LiveSoundEffect.revealCorrect);

      // Question 2 starts with 3s left -> questionStart, then deduplicated countdownTick.
      session.applyUpdate(
        LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.active,
          questionIndex: 1,
          totalQuestions: 2,
          questionSeconds: 10,
          serverTime: t0.toIso8601String(),
          deadline: t0.add(const Duration(seconds: 3)).toIso8601String(),
          revision: 5,
          question: const LiveQuestion(
            prompt: 'Question 2 ?',
            choices: ['Oui', 'Non'],
          ),
          leaderboard: session.room.leaderboard,
        ),
      );
      expect(played.last, LiveSoundEffect.questionStart);

      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(played.where((e) => e == LiveSoundEffect.countdownTick).length, 1);

      // ACTIVE -> REVEAL with zero points -> revealWrong.
      session.applyUpdate(
        const LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.reveal,
          questionIndex: 1,
          totalQuestions: 2,
          revision: 6,
          leaderboard: [
            LiveLeaderboardEntry(
              participantId: 'player-1',
              name: 'Lina',
              rank: 1,
              score: 900,
              lastPoints: 0,
            ),
          ],
        ),
      );
      expect(played.last, LiveSoundEffect.revealWrong);

      // REVEAL -> FINISHED -> podiumFanfare.
      session.applyUpdate(
        const LiveRoom(
          id: 'room-sfx',
          hostId: 'host-1',
          code: 'SFX123',
          title: 'Quiz sonore',
          state: LiveRoomState.finished,
          questionIndex: 1,
          totalQuestions: 2,
          revision: 7,
          leaderboard: [
            LiveLeaderboardEntry(
              participantId: 'player-1',
              name: 'Lina',
              rank: 1,
              score: 900,
            ),
          ],
        ),
      );
      expect(played.last, LiveSoundEffect.podiumFanfare);

      // Duplicate FINISHED snapshot does not replay fanfare.
      final totalPlayed = played.length;
      session.applyUpdate(session.room, resyncClock: true);
      expect(played.length, totalPlayed);
    });

    test('LiveSoundService persists mute preference and silences muted or demonstration rooms', () async {
      SharedPreferences.setMockInitialValues({
        'quizora_live_sound_muted': true,
      });
      final persistedService = LiveSoundService();
      addTearDown(persistedService.dispose);
      expect(await persistedService.loadMutePreference(), isTrue);
      expect(persistedService.isMuted, isTrue);

      await persistedService.setMuted(false);
      expect(persistedService.isMuted, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('quizora_live_sound_muted'), isFalse);

      final played = <LiveSoundEffect>[];
      final api = _SilentLiveApiClient(
        origin: Uri.parse('http://localhost:8081'),
        client: MockClient((_) async => _json({})),
      );
      addTearDown(api.close);
      final repo = LiveRepository(LiveService(api));

      final mutedSession = LiveRoomSessionProvider(
        repository: repo,
        socketService: LiveSocketService(api),
        currentUserId: 'player-1',
        soundService: LiveSoundService.silent(onPlay: played.add),
        initial: const LiveRoom(
          id: 'room-muted',
          hostId: 'host-1',
          code: 'MUTE1',
          title: 'Salon muet',
          state: LiveRoomState.lobby,
          revision: 1,
        ),
      );
      addTearDown(mutedSession.dispose);

      await mutedSession.toggleMute();
      expect(mutedSession.isMuted, isTrue);
      mutedSession.applyUpdate(
        const LiveRoom(
          id: 'room-muted',
          hostId: 'host-1',
          code: 'MUTE1',
          title: 'Salon muet',
          state: LiveRoomState.finished,
          revision: 2,
        ),
      );
      expect(played, isEmpty);

      final demoSession = LiveRoomSessionProvider(
        repository: repo,
        socketService: LiveSocketService(api),
        currentUserId: 'player-1',
        demonstration: true,
        soundService: LiveSoundService.silent(onPlay: played.add),
        initial: const LiveRoom(
          id: 'room-demo',
          hostId: 'host-1',
          code: 'DEMO1',
          title: 'Démo',
          state: LiveRoomState.lobby,
          revision: 1,
        ),
      );
      addTearDown(demoSession.dispose);

      demoSession.applyUpdate(
        const LiveRoom(
          id: 'room-demo',
          hostId: 'host-1',
          code: 'DEMO1',
          title: 'Démo',
          state: LiveRoomState.finished,
          revision: 2,
        ),
      );
      expect(played, isEmpty);
    });

    testWidgets(
      'LiveRoomScreen AppBar mute toggle switches volume icon and hides in demonstration mode',
      (tester) async {
        final api = _SilentLiveApiClient(
          origin: Uri.parse('http://localhost:8081'),
          client: MockClient((_) async => _json({})),
        );
        addTearDown(api.close);
        final liveRepo = LiveRepository(LiveService(api));

        const initial = LiveRoom(
          id: 'room-ui',
          hostId: 'host-1',
          code: 'UI1234',
          title: 'Salon UI',
          state: LiveRoomState.lobby,
          revision: 1,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ApiClient>.value(value: api),
              Provider<LiveRepository>.value(value: liveRepo),
            ],
            child: MaterialApp(
              theme: quizoraTheme(),
              home: LiveRoomScreen(
                profileOverride: const UserProfile(id: 'player-1'),
                soundService: LiveSoundService.silent(),
                initial: initial,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byIcon(LucideIcons.volume2), findsOneWidget);
        expect(find.byIcon(LucideIcons.volumeX), findsNothing);

        await tester.tap(find.byIcon(LucideIcons.volume2));
        await tester.pump();

        expect(find.byIcon(LucideIcons.volumeX), findsOneWidget);
        expect(find.byIcon(LucideIcons.volume2), findsNothing);

        await tester.tap(find.byIcon(LucideIcons.volumeX));
        await tester.pump();

        expect(find.byIcon(LucideIcons.volume2), findsOneWidget);

        // Demonstration mode hides the sound button.
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ApiClient>.value(value: api),
              Provider<LiveRepository>.value(value: liveRepo),
            ],
            child: MaterialApp(
              theme: quizoraTheme(),
              home: LiveRoomScreen(
                key: const ValueKey('demo-sound-hidden'),
                profileOverride: const UserProfile(id: 'player-1'),
                demonstration: true,
                initial: initial,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byIcon(LucideIcons.volume2), findsNothing);
        expect(find.byIcon(LucideIcons.volumeX), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'StudioScreen allows deleting own quiz via actions sheet with confirmation',
      (tester) async {
        final deletedIds = <String>[];
        var drafts = <Map<String, Object?>>[
          {
            'id': 'quiz-del-1',
            'shareCode': 'DEL12345',
            'published': true,
            'content': {
              'title': 'Quiz à supprimer',
              'subject': 'Sciences',
              'description': 'Brouillon test',
              'difficulty': 'EASY',
              'visibility': 'PUBLIC',
              'durationSeconds': 60,
              'maxAttempts': 1,
              'questions': [
                {
                  'prompt': '2 + 2 ?',
                  'type': 'MCQ',
                  'choices': ['3', '4'],
                  'correct': [1],
                  'points': 1,
                },
              ],
            },
          },
        ];

        final api = ApiClient(
          origin: Uri.parse('http://localhost:8081'),
          client: MockClient((request) async {
            if (request.url.path == '/api/quizzes' && request.method == 'GET') {
              return _json(drafts);
            }
            if (request.url.path == '/api/reviews' && request.method == 'GET') {
              return _json([]);
            }
            if (request.url.path == '/api/quizzes/quiz-del-1' &&
                request.method == 'DELETE') {
              deletedIds.add('quiz-del-1');
              drafts = [];
              return http.Response('', 204);
            }
            return _json({});
          }),
        );
        addTearDown(api.close);

        final authProvider = AuthProvider(
          apiClient: api,
          repository: AuthRepository(AuthService(api)),
          storage: AuthStorage.inMemory(),
        );
        final studioProvider = StudioProvider(
          quizRepository: QuizRepository(QuizService(api)),
          attemptRepository: AttemptRepository(AttemptService(api)),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ApiClient>.value(value: api),
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
              ChangeNotifierProvider<StudioProvider>.value(
                value: studioProvider,
              ),
            ],
            child: MaterialApp(
              theme: quizoraTheme(),
              home: const Scaffold(body: StudioScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Quiz à supprimer'), findsOneWidget);

        // Open the draft actions sheet via the ellipsis button.
        final ellipsis = find.byIcon(LucideIcons.ellipsis);
        await tester.ensureVisible(ellipsis);
        await tester.pumpAndSettle();
        await tester.tap(ellipsis);
        await tester.pumpAndSettle();

        final deleteTile = find.text('Supprimer le quiz');
        expect(deleteTile, findsOneWidget);
        await tester.ensureVisible(deleteTile);
        await tester.tap(deleteTile);
        await tester.pumpAndSettle();

        // Confirmation dialog appears.
        expect(find.text('Supprimer le quiz ?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
        await tester.pumpAndSettle();

        expect(deletedIds, ['quiz-del-1']);
        expect(find.text('Quiz à supprimer'), findsNothing);
        expect(find.text('Quiz supprimé.'), findsOneWidget);
      },
    );
  });
}
