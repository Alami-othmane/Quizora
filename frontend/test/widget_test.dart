import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quizora/api.dart';
import 'package:quizora/editor.dart';
import 'package:quizora/live.dart';
import 'package:quizora/theme.dart';
import 'package:quizora/studio.dart';
import 'package:quizora/main.dart';

http.Response jsonResponse(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

final quiz = <String, dynamic>{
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
  testWidgets('affiche et filtre la bibliothèque sur écran large', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1260, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calls = <Uri>[];
    final api = QuizoraApi(
      origin: Uri.parse('https://quizora.test'),
      client: MockClient((request) async {
        calls.add(request.url);
        return jsonResponse(
          request.url.queryParameters['q'] == 'inconnu' ? [] : [quiz],
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Quiz populaires'), findsOneWidget);
    expect(find.text(quiz['title'] as String), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(NavigationRail))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('Bibliothèque'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'inconnu');
    await tester.tap(find.text('Rechercher'));
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters['q'], 'inconnu');
    expect(
      find.text('Aucun quiz ne correspond à votre recherche.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'conserve un code privé après connexion et soumet un QCM sur mobile',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deadline = DateTime.now()
          .add(const Duration(minutes: 1))
          .toIso8601String();
      Json attempt({required bool done, bool saved = false}) => {
        'deadline': deadline,
        'serverTime': DateTime.now().toIso8601String(),
        'result': {
          'id': 'attempt-1',
          'title': quiz['title'],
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
      final api = QuizoraApi(
        origin: Uri.parse('https://quizora.test'),
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/library/share/code-de-partage':
              return jsonResponse(quiz);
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

      await tester.pumpWidget(MyApp(api: api, shareCode: 'code-de-partage'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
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
    final api = QuizoraApi(
      client: MockClient((request) async => fail('Requête inattendue')),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: quizoraTheme(),
        home: EditorPage(
          api: api,
          draft: {
            'id': 'draft-1',
            'published': true,
            'shareCode': 'abc123',
            'content': {
              'title': 'Logique et nombres',
              'subject': 'Mathématiques',
              'questions': [
                {
                  'prompt': 'Quel est le double de 2 ?',
                  'points': 1,
                  'type': 'MCQ',
                  'choices': ['4', '6'],
                  'correct': [0],
                },
              ],
            },
          },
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
    final api = QuizoraApi(
      client: MockClient((request) async => fail('Requête inattendue')),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: quizoraTheme(),
        home: RoomPage(
          api: api,
          profile: {'id': 'me'},
          initial: {
            'id': 'live-1',
            'hostId': 'host',
            'title': 'Finale',
            'code': 'ABCD1234',
            'state': 'FINISHED',
            'leaderboard': [
              {
                'rank': 1,
                'name': 'Othmane Alami',
                'score': 842,
                'participantId': 'me',
              },
              {
                'rank': 2,
                'name': 'Lina',
                'score': 790,
                'participantId': 'other',
              },
            ],
          },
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
    final api = QuizoraApi(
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
    await tester.pumpWidget(
      MaterialApp(
        theme: quizoraTheme(),
        home: Scaffold(body: Studio(api: api, teacher: false)),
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
