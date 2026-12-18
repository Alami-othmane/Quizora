import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quizora/core/network/api_client.dart';
import 'package:quizora/features/auth/services/auth_storage.dart';
import 'package:quizora/main.dart';

const origin = String.fromEnvironment(
  'QUIZORA_API_ORIGIN',
  defaultValue: 'http://10.0.2.2:8080',
);
const password = 'integration-only-password';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ouvre un quiz privé réel et enregistre un résultat', (
    tester,
  ) async {
    final url = Uri.parse(origin);
    final setup = ApiClient(origin: url);
    final app = ApiClient(origin: url);
    addTearDown(setup.close);
    addTearDown(app.close);

    final nonce = DateTime.now().microsecondsSinceEpoch;
    final author = await setup.post('/auth/register', {
      'email': 'creator-$nonce@integration.quizora.test',
      'password': password,
      'name': 'Créateur intégration',
      'role': 'CREATOR',
    });
    setup.token = author['token'] as String;
    final draft = await setup.post('/quizzes', {
      'title': 'Quiz privé intégration',
      'subject': 'Logique',
      'description': 'Une question en conditions réelles.',
      'difficulty': 'EASY',
      'visibility': 'PRIVATE',
      'durationSeconds': 90,
      'maxAttempts': 1,
      'questions': [
        {
          'prompt': 'Quelle est la valeur de deux plus deux ?',
          'type': 'MCQ',
          'choices': ['Quatre', 'Cinq'],
          'correct': [0],
          'points': 1,
        },
      ],
    });
    await setup.postVoid("/quizzes/${draft['id']}/publication");
    final email = 'learner-$nonce@integration.quizora.test';
    await setup.post('/auth/register', {
      'email': email,
      'password': password,
      'name': 'Othmane Alami',
      'role': 'PARTICIPANT',
    });

    await tester.pumpWidget(
      QuizoraApp(
        apiClient: app,
        shareCode: draft['shareCode'] as String,
        authStorage: AuthStorage.inMemory(),
      ),
    );
    await waitFor(tester, find.text('Commencer'));
    await tester.ensureVisible(find.text('Commencer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Se connecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se connecter'));
    await waitFor(tester, find.text('Quatre'));
    await tester.ensureVisible(find.text('Quatre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quatre'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Terminer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminer'));
    await waitFor(tester, find.text('1 / 1 · Terminé'));

    expect((await app.get('/profile'))['name'], 'Othmane Alami');
    final history = await app.getList('/attempts');
    expect(history.single['status'], 'COMPLETED');
    expect(history.single['score'], 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('inscrit un créateur et publie un quiz depuis le studio', (
    tester,
  ) async {
    final app = ApiClient(origin: Uri.parse(origin));
    addTearDown(app.close);
    final nonce = DateTime.now().microsecondsSinceEpoch;
    final email = 'studio-$nonce@integration.quizora.test';

    await tester.pumpWidget(
      QuizoraApp(apiClient: app, authStorage: AuthStorage.inMemory()),
    );
    await tapVisible(tester, find.text('Se connecter'));
    await tapVisible(tester, find.text('Créer un compte'));
    expect(find.text('Enseignant'), findsNothing);
    await tapVisible(tester, find.text('Créateur'));

    final fields = find.byType(TextFormField);
    await enter(tester, fields.at(0), 'Othmane Alami');
    await enter(tester, fields.at(1), email);
    await enter(tester, fields.at(2), password);
    await tapVisible(tester, find.text('Créer mon compte'));
    await waitFor(tester, find.textContaining('Bonjour, Othmane Alami'));
    expect((await app.get('/profile'))['role'], 'CREATOR');

    await tapVisible(tester, find.byIcon(LucideIcons.squarePen));
    await tapVisible(tester, find.text('Nouveau quiz'));
    await tapVisible(tester, find.text('Créer manuellement'));
    await enter(tester, find.byKey(const ValueKey('Titre')), 'Quiz Studio');
    await enter(tester, find.byKey(const ValueKey('Sujet')), 'Mathématiques');
    await tapVisible(tester, find.text('Ajouter une question'));
    await enter(
      tester,
      find.byKey(const ValueKey('Énoncé')),
      'Combien font deux plus deux ?',
    );
    await enter(tester, find.byKey(const ValueKey('Choix 1')), 'Quatre');
    await enter(tester, find.byKey(const ValueKey('Choix 2')), 'Cinq');
    await tapVisible(tester, find.byType(Checkbox).first);
    await tapVisible(tester, find.text('Enregistrer'));

    await tapVisible(tester, find.text('Modifier'));
    await enter(
      tester,
      find.byKey(const ValueKey('Titre')),
      'Quiz Studio vérifié',
    );
    await tapVisible(tester, find.text('Enregistrer et publier'));
    await tapVisible(tester, find.text('Partager'));
    final draft = (await app.getList('/quizzes')).single;
    expect(draft['published'], isTrue);
    final shared = await app.get("/library/share/${draft['shareCode']}");
    expect(shared['title'], 'Quiz Studio vérifié');
    expect(shared['questionCount'], 1);
    expect(find.text('Partager le quiz'), findsOneWidget);
    await tapVisible(tester, find.text('Fermer'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reçoit la question et le podium par WebSocket en direct', (
    tester,
  ) async {
    final url = Uri.parse(origin);
    final host = ApiClient(origin: url);
    final app = ApiClient(origin: url);
    addTearDown(host.close);
    addTearDown(app.close);
    final nonce = DateTime.now().microsecondsSinceEpoch;
    final author = await host.post('/auth/register', {
      'email': 'host-$nonce@integration.quizora.test',
      'password': password,
      'name': 'Hôte intégration',
      'role': 'CREATOR',
    });
    host.token = author['token'] as String;
    final draft = await host.post('/quizzes', {
      'title': 'Finale intégration',
      'subject': 'Mathématiques',
      'description': '',
      'difficulty': 'EASY',
      'visibility': 'PRIVATE',
      'durationSeconds': 90,
      'maxAttempts': 1,
      'questions': [
        {
          'prompt': 'Quel est le premier nombre pair positif ?',
          'type': 'MCQ',
          'choices': ['Deux', 'Trois'],
          'correct': [0],
          'points': 1,
        },
      ],
    });
    await host.postVoid("/quizzes/${draft['id']}/publication");
    final room = await host.post('/live', {
      'quizId': draft['id'],
      'questionSeconds': 15,
    });
    final path = "/live/${room['id']}";
    final email = 'player-$nonce@integration.quizora.test';
    await host.post('/auth/register', {
      'email': email,
      'password': password,
      'name': 'Othmane Alami',
      'role': 'PARTICIPANT',
    });

    await tester.pumpWidget(
      QuizoraApp(apiClient: app, authStorage: AuthStorage.inMemory()),
    );
    await tapVisible(tester, find.text('Se connecter'));
    final fields = find.byType(TextFormField);
    await enter(tester, fields.at(0), email);
    await enter(tester, fields.at(1), password);
    await tapVisible(tester, find.text('Se connecter'));
    await waitFor(tester, find.textContaining('Bonjour, Othmane Alami'));
    await tapVisible(tester, find.byIcon(LucideIcons.zap));
    await tapVisible(tester, find.text('Rejoindre un salon'));
    await enter(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      room['code'] as String,
    );
    await tapVisible(tester, find.text('Valider'));
    await waitFor(tester, find.text('Synchronisé'));

    await host.post('$path/next');
    await tapVisible(tester, find.text('Deux'));
    await tapVisible(tester, find.text('Envoyer ma réponse'));
    await waitFor(tester, find.text('Manche terminée'), ticks: 220);
    await host.post('$path/next');
    await waitFor(tester, find.text('Podium'));

    final result = await app.get(path);
    expect(result['state'], 'FINISHED');
    final rank = (result['leaderboard'] as List).cast<JsonMap>().single;
    expect(rank['score'] as int, greaterThan(0));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  int ticks = 150,
}) async {
  for (var i = 0; i < ticks && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsOneWidget);
}

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty &&
      find.byType(Scrollable).evaluate().isNotEmpty) {
    await tester.pumpAndSettle();
  }
  await waitFor(tester, target);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, Finder target, String value) async {
  await waitFor(tester, target);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.enterText(target, value);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}
