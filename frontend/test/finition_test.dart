import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:quizora/core/constants/enums.dart';
import 'package:quizora/core/network/api_client.dart';
import 'package:quizora/core/theme/app_theme.dart';
import 'package:quizora/core/widgets/app_layout.dart';
import 'package:quizora/core/widgets/common_widgets.dart';
import 'package:quizora/features/attempts/repositories/attempt_repository.dart';
import 'package:quizora/features/attempts/services/attempt_service.dart';
import 'package:quizora/features/auth/models/auth_models.dart';
import 'package:quizora/features/auth/providers/auth_provider.dart';
import 'package:quizora/features/auth/repositories/auth_repository.dart';
import 'package:quizora/features/auth/services/auth_service.dart';
import 'package:quizora/features/live/models/live_models.dart';
import 'package:quizora/features/live/providers/live_provider.dart';
import 'package:quizora/features/live/repositories/live_repository.dart';
import 'package:quizora/features/live/screens/live_room_screen.dart';
import 'package:quizora/features/live/screens/live_rooms_screen.dart';
import 'package:quizora/features/live/services/live_service.dart';
import 'package:quizora/features/quizzes/models/quiz_models.dart';
import 'package:quizora/features/quizzes/providers/studio_provider.dart';
import 'package:quizora/features/quizzes/repositories/quiz_repository.dart';
import 'package:quizora/features/quizzes/screens/quiz_editor_screen.dart';
import 'package:quizora/features/quizzes/services/quiz_service.dart';
import 'package:quizora/features/quizzes/widgets/quiz_card.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Socket extends Fake implements WebSocketChannel {
  final handshake = Completer<void>();
  final messages = StreamController<String>();
  @override
  final _Sink sink = _Sink();
  @override
  int? closeCode;
  @override
  Future<void> get ready => handshake.future;
  @override
  Stream<String> get stream => messages.stream;

  void emit(JsonMap data) => messages.add(jsonEncode(data));
}

class _Sink extends Fake implements WebSocketSink {
  final sent = <JsonMap>[];
  @override
  void add(dynamic event) => sent.add(jsonDecode(event as String) as JsonMap);
  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}
}

class _LiveApiClient extends ApiClient {
  _LiveApiClient(this.sockets)
    : super(client: MockClient((request) async => fail('HTTP inattendu'))) {
    token = 'jeton-test';
  }

  final List<_Socket> sockets;
  int opened = 0;

  @override
  WebSocketChannel connectLiveSocket() => sockets[opened++];
}

LiveRoom _room(LiveRoomState state, List<LiveLeaderboardEntry> rows) =>
    LiveRoom(
      id: 'salon-1',
      code: 'ABC123',
      state: state,
      title: 'Quiz de recette',
      hostId: 'hote',
      revision: 3,
      leaderboard: rows,
    );

LiveLeaderboardEntry _rank(String name, int rank, int score) =>
    LiveLeaderboardEntry(
      participantId: name,
      name: name,
      rank: rank,
      score: score,
    );

Widget _page(Widget home) => MaterialApp(theme: quizoraTheme(), home: home);

void _mobile(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
    'attend la confirmation du bon salon et retire le statut en cas de coupure',
    (tester) async {
      final first = _Socket();
      final second = _Socket();
      final third = _Socket();
      final api = _LiveApiClient([first, second, third]);
      addTearDown(api.close);
      final liveRepo = LiveRepository(LiveService(api));
      final snapshot = _room(LiveRoomState.lobby, const []);
      final snapshotJson = snapshot.toJson();
      final update = {'type': 'room', 'room': snapshotJson};

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: api),
            Provider<LiveRepository>.value(value: liveRepo),
          ],
          child: _page(
            LiveRoomScreen(
              profileOverride: const UserProfile(id: 'moi'),
              initial: snapshot,
            ),
          ),
        ),
      );
      expect(find.text('Le salon attend ses participants.'), findsOneWidget);
      first.emit(update);
      await tester.pumpAndSettle();
      expect(find.text('Synchronisé'), findsNothing);

      first.handshake.complete();
      await tester.pump();
      expect(first.sink.sent.single, {
        'roomId': 'salon-1',
        'token': 'jeton-test',
      });
      first.emit({'type': 'heartbeat'});
      first.emit({
        'type': 'room',
        'room': {...snapshotJson, 'id': 'autre-salon'},
      });
      await tester.pump();
      expect(find.text('Connexion au salon…'), findsOneWidget);
      first.emit(update);
      await tester.pumpAndSettle();
      expect(find.text('Synchronisé'), findsOneWidget);

      unawaited(first.messages.close());
      await tester.pumpAndSettle();
      expect(find.text('Synchronisé'), findsNothing);
      expect(find.text('Connexion perdue. Reconnexion…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      second.handshake.complete();
      await tester.pump();
      expect(find.text('Synchronisé'), findsNothing);
      second.emit(update);
      await tester.pumpAndSettle();
      expect(find.text('Synchronisé'), findsOneWidget);
      await tester.pump(const Duration(seconds: 46));
      expect(find.text('Connexion perdue. Reconnexion…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      third.handshake.complete();
      await tester.pump();
      third.closeCode = 1008;
      unawaited(third.messages.close());
      await tester.pumpAndSettle();
      expect(find.text('Accès au salon refusé'), findsOneWidget);
      expect(find.text('Synchronisé'), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(api.opened, 3);
      await tester.pumpWidget(const SizedBox.shrink());
      unawaited(second.messages.close());
    },
  );

  testWidgets('annonce le zéro et les ex æquo sans attribuer de trophée', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _LiveApiClient([]);
    addTearDown(api.close);
    final liveRepo = LiveRepository(LiveService(api));
    final zero = [_rank('Alice', 1, 0), _rank('Robin', 1, 0)];

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: api),
          Provider<LiveRepository>.value(value: liveRepo),
        ],
        child: _page(
          LiveRoomScreen(
            key: const ValueKey('replay'),
            profileOverride: const UserProfile(id: 'Alice'),
            initial: _room(LiveRoomState.reveal, zero),
            demonstration: true,
          ),
        ),
      ),
    );
    expect(api.opened, 0);
    expect(find.text('Données de démonstration'), findsOneWidget);
    expect(find.text('Aperçu hors ligne. Résultats simulés.'), findsOneWidget);
    expect(find.text('Classement provisoire'), findsOneWidget);
    expect(find.text('Aucun point marqué.'), findsOneWidget);
    expect(find.text('0 pts'), findsNWidgets(2));
    expect(find.text('Rang 1'), findsNothing);
    expect(find.text('Synchronisé'), findsNothing);
    expect(find.byIcon(LucideIcons.trophy), findsNothing);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: api),
          Provider<LiveRepository>.value(value: liveRepo),
        ],
        child: _page(
          LiveRoomScreen(
            key: const ValueKey('finale'),
            profileOverride: const UserProfile(
              id: 'Alice',
              email: 'participant@demo.quizora.test',
            ),
            initial: _room(LiveRoomState.finished, [
              _rank('Alice', 1, 42),
              _rank('Robin', 1, 42),
              _rank('Sam', 3, 25),
            ]),
          ),
        ),
      ),
    );
    expect(find.text('Compte de démonstration'), findsOneWidget);
    expect(find.text('Aperçu hors ligne. Résultats simulés.'), findsNothing);
    expect(find.text('Classement final'), findsOneWidget);
    expect(find.text('Rang 1 ex æquo'), findsNWidgets(2));
    expect(find.text('Rang 3'), findsOneWidget);
    expect(find.byIcon(LucideIcons.trophy), findsNothing);
  });

  testWidgets('affiche les textes complets à 360 px avec agrandissement', (
    tester,
  ) async {
    _mobile(tester);
    const label = 'Salons rejoints ou animés';
    const title =
        'Un titre de quiz suffisamment long pour occuper plusieurs lignes sur mobile';
    const description =
        'La description entière doit rester visible, même avec du texte agrandi.';
    await tester.pumpWidget(
      _page(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.4),
          ),
          child: Scaffold(
            body: Board(
              title: '',
              children: [
                const AdaptiveTiles(
                  minWidth: 138,
                  children: [
                    MetricTile(label, '1', LucideIcons.zap),
                    MetricTile('Réussite globale', '50 %', LucideIcons.target),
                  ],
                ),
                QuizCard(
                  quiz: const QuizSummary(
                    id: 'quiz-mobile',
                    subject: 'Culture générale',
                    title: title,
                    description: description,
                    difficulty: QuizDifficulty.easy,
                    questionCount: 4,
                    durationSeconds: 30,
                    maxAttempts: 1,
                  ),
                  onStart: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    for (final text in [label, title, description]) {
      final finder = find.text(text);
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.widget<Text>(finder).maxLines, isNull);
    }
    final start = find.widgetWithText(FilledButton, 'Commencer');
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    expect(start.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'laisse le dernier champ de l’éditeur accessible avec le clavier',
    (tester) async {
      _mobile(tester);
      final api = ApiClient(
        client: MockClient((request) async => fail('HTTP inattendu')),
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
          child: _page(
            const QuizEditorScreen(
              draft: QuizDraft(
                id: 'draft-1',
                content: QuizContent(
                  title: 'Mon quiz',
                  subject: 'Culture générale',
                  questions: [
                    QuestionModel(
                      type: QuestionType.mcq,
                      prompt: 'Quelle réponse choisir ?',
                      choices: ['Première', 'Seconde'],
                      points: 1,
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
      final lastField = find.byKey(const ValueKey('Choix 2'));
      final preview = find.widgetWithText(OutlinedButton, 'Aperçu');
      final save = find.widgetWithText(OutlinedButton, 'Enregistrer');
      final publish = find.widgetWithText(
        FilledButton,
        'Enregistrer et publier',
      );
      await tester.ensureVisible(lastField);
      await tester.pumpAndSettle();
      expect(lastField.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(lastField).bottom,
        lessThan(tester.getRect(preview).top),
      );
      await tester.showKeyboard(lastField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(lastField);
      await tester.pumpAndSettle();
      expect(lastField.hitTestable(), findsOneWidget);
      expect(tester.getRect(lastField).bottom, lessThanOrEqualTo(480));
      expect(preview, findsNothing);
      await tester.enterText(lastField, 'Réponse modifiée');
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      for (final button in [preview, save, publish]) {
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      expect(find.text('Réponse modifiée'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'annonce le chargement et permet de réessayer jusqu’à l’état vide',
    (tester) async {
      _mobile(tester);
      final response = Completer<http.Response>();
      var calls = 0;
      final api = ApiClient(
        client: MockClient((request) {
          calls++;
          return calls == 1
              ? response.future
              : Future.value(http.Response('[]', 200));
        }),
      );
      addTearDown(api.close);

      final authRepo = AuthRepository(AuthService(api));
      final liveRepo = LiveRepository(LiveService(api));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: api),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(apiClient: api, repository: authRepo),
            ),
            ChangeNotifierProvider<LiveRoomsProvider>(
              create: (_) => LiveRoomsProvider(liveRepo),
            ),
          ],
          child: _page(const Scaffold(body: LiveRoomsScreen())),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel('Chargement'), findsOneWidget);
      response.complete(
        http.Response('{"detail":"Service temporairement indisponible"}', 503),
      );
      await tester.pumpAndSettle();
      expect(find.text('Service temporairement indisponible'), findsOneWidget);
      final retry = find.widgetWithText(TextButton, 'Réessayer');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Aucun salon dans votre historique.'), findsOneWidget);
      final join = find.widgetWithText(FilledButton, 'Rejoindre un salon');
      await tester.ensureVisible(join);
      await tester.pumpAndSettle();
      expect(join.hitTestable(), findsOneWidget);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    },
  );
}
