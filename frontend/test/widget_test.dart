import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quizora/core/constants/enums.dart';
import 'package:quizora/core/network/api_client.dart';
import 'package:quizora/core/router/workspace_shell.dart';
import 'package:quizora/core/theme/app_theme.dart';
import 'package:quizora/features/attempts/repositories/attempt_repository.dart';
import 'package:quizora/features/attempts/services/attempt_service.dart';
import 'package:quizora/features/auth/models/auth_models.dart';
import 'package:quizora/features/auth/providers/auth_provider.dart';
import 'package:quizora/features/auth/repositories/auth_repository.dart';
import 'package:quizora/features/auth/services/auth_service.dart';
import 'package:quizora/features/live/models/live_models.dart';
import 'package:quizora/features/live/repositories/live_repository.dart';
import 'package:quizora/features/live/screens/live_room_screen.dart';
import 'package:quizora/features/live/services/live_service.dart';
import 'package:quizora/features/quizzes/models/quiz_models.dart';
import 'package:quizora/features/quizzes/providers/studio_provider.dart';
import 'package:quizora/features/quizzes/repositories/quiz_repository.dart';
import 'package:quizora/features/quizzes/screens/quiz_editor_screen.dart';
import 'package:quizora/features/quizzes/screens/studio_screen.dart';
import 'package:quizora/features/quizzes/services/quiz_service.dart';
import 'package:quizora/main.dart';

http.Response jsonResponse(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

final quizJson = <String, dynamic>{
  'id': 'quiz-1',
  'title': 'Logique et nombres',
  'description': 'Trouvez les nombres pairs.',
  'subject': 'Mathématiques',
  'difficulty': 'EASY',
  'durationSeconds': 60,
  'maxAttempts': 2,
  'questionCount': 1,
};

void main() {
  testWidgets(
    'affiche l’écran d’accueil puis filtre la bibliothèque sur écran large',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1260, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final calls = <Uri>[];
      final api = ApiClient(
        origin: Uri.parse('https://quizora.test'),
        client: MockClient((request) async {
          calls.add(request.url);
          return jsonResponse(
            request.url.queryParameters['q'] == 'inconnu' ? [] : [quizJson],
          );
        }),
      );
      addTearDown(api.close);

      await tester.pumpWidget(QuizoraApp(apiClient: api));
      await tester.pumpAndSettle();
      expect(
        find.text('Apprenez, révisez et jouez en direct.'),
        findsOneWidget,
      );
      expect(find.text('Quiz terminés'), findsNothing);
      expect(
        Theme.of(tester.element(find.text('Explorer les quiz'))).brightness,
        Brightness.light,
      );
      expect(
        Theme.of(tester.element(find.text('Explorer les quiz')))
            .textTheme
            .bodyMedium
            ?.fontFamily,
        appFontFamily,
      );

      await tester.tap(find.text('Explorer les quiz'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text(quizJson['title'] as String), findsOneWidget);
      // Anonymous users cannot enter a private quiz code directly from the library
      expect(find.text('Saisir un code'), findsNothing);

      // Open filter bottom sheet and apply a difficulty filter
      await tester.tap(find.bySemanticsLabel('Filtrer les quiz'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les quiz'), findsOneWidget);
      await tester.tap(find.text('Difficile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer les filtres'));
      await tester.pumpAndSettle();
      expect(calls.last.queryParameters['difficulty'], 'HARD');

      await tester.enterText(find.byType(TextField).first, 'inconnu');
      await tester.tap(find.text('Rechercher'));
      await tester.pumpAndSettle();
      expect(calls.last.queryParameters['q'], 'inconnu');
      expect(
        find.text('Aucun quiz ne correspond à votre recherche.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'conserve un code privé après connexion et soumet un QCM sur mobile',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deadline = DateTime.now()
          .add(const Duration(minutes: 1))
          .toIso8601String();
      JsonMap attempt({required bool done, bool saved = false}) => {
        'deadline': deadline,
        'serverTime': DateTime.now().toIso8601String(),
        'result': {
          'id': 'attempt-1',
          'title': quizJson['title'],
          'status': done ? 'COMPLETED' : 'ACTIVE',
          'score': done ? 1 : null,
          'maxScore': 1,
        },
        'questions': [
          {
            'index': 0,
            'prompt': 'Quel nombre est pair ?',
            'type': 'MCQ',
            'choices': ['2', '3'],
            'points': 1,
          },
        ],
        'answers': [
          if (saved || done)
            {
              'index': 0,
              'response': {
                'choices': [0],
              },
              'points': done ? 1 : null,
            },
        ],
      };
      final api = ApiClient(
        origin: Uri.parse('https://quizora.test'),
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/library/share/code-de-partage':
              return jsonResponse(quizJson);
            case '/api/auth/login':
              return jsonResponse({
                'token': 'test-token',
                'profile': {
                  'id': 'learner',
                  'name': 'Lina',
                  'role': 'PARTICIPANT',
                },
              });
            case '/api/quizzes/quiz-1/attempts':
              expect(request.headers['authorization'], 'Bearer test-token');
              expect(jsonDecode(request.body), {'code': 'code-de-partage'});
              return jsonResponse(attempt(done: false));
            case '/api/attempts/attempt-1/answers/0':
              expect(request.method, 'PUT');
              expect(jsonDecode(request.body), {
                'choices': [0],
              });
              return jsonResponse(attempt(done: false, saved: true));
            case '/api/attempts/attempt-1/submit':
              return jsonResponse(attempt(done: true));
            default:
              fail('Requête inattendue ${request.url}');
          }
        }),
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        QuizoraApp(apiClient: api, shareCode: 'code-de-partage'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuizoraBottomBar), findsOneWidget);
      await tester.ensureVisible(find.text('Commencer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Commencer'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'lina@quizora.test',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'a-password');
      await tester.ensureVisible(find.text('Se connecter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.ensureVisible(find.text('Terminer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terminer'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1 · Terminé'), findsOneWidget);
    },
  );

  testWidgets('affiche un éditeur mobile et un aperçu sans requête', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ApiClient(
      client: MockClient((request) async => fail('Requête inattendue')),
    );
    addTearDown(api.close);
    final quizRepo = QuizRepository(QuizService(api));
    final attemptRepo = AttemptRepository(AttemptService(api));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: api),
          ChangeNotifierProvider<StudioProvider>(
            create: (_) => StudioProvider(
              quizRepository: quizRepo,
              attemptRepository: attemptRepo,
            ),
          ),
        ],
        child: MaterialApp(
          theme: quizoraTheme(),
          home: const QuizEditorScreen(
            draft: QuizDraft(
              id: 'draft-1',
              published: true,
              shareCode: 'abc123',
              content: QuizContent(
                title: 'Logique et nombres',
                subject: 'Mathématiques',
                questions: [
                  QuestionModel(
                    prompt: 'Quel est le double de 2 ?',
                    points: 1,
                    type: QuestionType.mcq,
                    choices: ['4', '6'],
                    correct: [0],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aperçu'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(
        of: dialog,
        matching: find.text('Quel est le double de 2 ?'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.descendant(of: dialog, matching: find.text('4')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Publication et partage'));
    await tester.pumpAndSettle();
    expect(find.text('Partager la version publiée'), findsOneWidget);
    expect(find.text('Enregistrer').hitTestable(), findsOneWidget);
  });

  testWidgets('affiche le podium et les scores fournis par le salon', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(380, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ApiClient(
      client: MockClient((request) async => fail('Requête inattendue')),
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
          home: const LiveRoomScreen(
            profileOverride: UserProfile(id: 'me'),
            initial: LiveRoom(
              id: 'live-1',
              hostId: 'host',
              title: 'Finale',
              code: 'ABCD1234',
              state: LiveRoomState.finished,
              leaderboard: [
                LiveLeaderboardEntry(
                  rank: 1,
                  name: 'Othmane Alami',
                  score: 842,
                  participantId: 'me',
                ),
                LiveLeaderboardEntry(
                  rank: 2,
                  name: 'Lina',
                  score: 790,
                  participantId: 'other',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Podium'), findsOneWidget);
    expect(find.text('Othmane Alami'), findsOneWidget);
    expect(find.text('842 pts'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('rafraîchit le studio après une publication', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var published = false;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/api/quizzes/id/publication') {
          published = true;
          return jsonResponse({});
        }
        if (request.url.path == '/api/quizzes') {
          return jsonResponse([
            {
              'id': 'id',
              'published': published,
              'content': {
                'title': 'Mon quiz',
                'subject': 'Logique',
                'visibility': 'PUBLIC',
                'questions': [],
              },
            },
          ]);
        }
        if (request.url.path == '/api/reviews') return jsonResponse([]);
        fail('Requête inattendue ${request.url}');
      }),
    );
    addTearDown(api.close);

    final authRepo = AuthRepository(AuthService(api));
    final quizRepo = QuizRepository(QuizService(api));
    final attemptRepo = AttemptRepository(AttemptService(api));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: api),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(apiClient: api, repository: authRepo),
          ),
          ChangeNotifierProvider<StudioProvider>(
            create: (_) => StudioProvider(
              quizRepository: quizRepo,
              attemptRepository: attemptRepo,
            ),
          ),
        ],
        child: MaterialApp(
          theme: quizoraTheme(),
          home: const Scaffold(body: StudioScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Publier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publier'));
    await tester.pumpAndSettle();
    expect(find.text('Publié'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
