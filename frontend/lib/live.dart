import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'api.dart';
import 'components.dart';
import 'ui.dart';

class LivePage extends StatefulWidget {
  const LivePage({
    super.key,
    required this.api,
    required this.profile,
    required this.canHost,
  });
  final QuizoraApi api;
  final Json profile;
  final bool canHost;

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  late var rooms = widget.api.list('/live');

  void refresh() => setState(() {
    rooms = widget.api.list('/live');
  });

  Future<void> showRoom(Future<Json> Function() load) =>
      perform(context, () async {
        final room = await load();
        if (!mounted) return;
        await openPage(
          context,
          RoomPage(api: widget.api, profile: widget.profile, initial: room),
        );
        if (mounted) refresh();
      });

  Future<void> join() async {
    final code = await prompt(
      context,
      'Rejoindre une compétition',
      'Code du salon',
    );
    if (mounted && code != null) {
      await showRoom(() => widget.api.post('/live/join', {'code': code}));
    }
  }

  @override
  Widget build(BuildContext context) => Board(
    title: 'Compétitions en direct',
    children: [
      _RoomBanner(
        title: 'Rejoindre une compétition',
        status: 'Salons Quizora',
        details: widget.canHost
            ? 'Rejoignez un salon par son code, ou ouvrez-en un depuis un quiz publié dans le Studio.'
            : 'Saisissez le code partagé par l’hôte pour entrer dans son salon.',
        action: FilledButton.icon(
          onPressed: join,
          icon: const Icon(Icons.bolt_rounded),
          label: const Text('Rejoindre un salon'),
        ),
      ),
      const SectionHeading('Mes salons', icon: Icons.sensors),
      AsyncContent(
        future: rooms,
        onRetry: refresh,
        builder: (items) => [
          if (items.isEmpty)
            const EmptyState(
              'Aucun salon dans votre historique.',
              icon: Icons.bolt_outlined,
            ),
          for (final room in items)
            Panel(
              child: ListTile(
                leading: const Icon(Icons.sensors, color: violet),
                title: Text(room['title'] as String),
                subtitle: Text(label(room['state'])),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    showRoom(() => widget.api.get("/live/${room['id']}")),
              ),
            ),
        ],
      ),
    ],
  );
}

class RoomPage extends StatefulWidget {
  const RoomPage({
    super.key,
    required this.api,
    required this.profile,
    required this.initial,
    this.demonstration = false,
  });
  final QuizoraApi api;
  final Json profile;
  final Json initial;
  final bool demonstration;

  @override
  State<RoomPage> createState() => _RoomPageState();
}

enum _RoomConnection { connecting, synchronized, reconnecting, denied }

class _RoomPageState extends State<RoomPage> {
  late Json room = widget.initial;
  final selected = <int>{};
  final clock = Stopwatch();
  WebSocketChannel? channel;
  StreamSubscription<dynamic>? subscription;
  Timer? timer;
  Timer? retry;
  Timer? watchdog;
  _RoomConnection connection = _RoomConnection.connecting;
  bool answered = false;
  bool busy = false;
  int atReceipt = 0;

  String get id => room['id'] as String;
  String get state => room['state'] as String;
  bool get host => room['hostId'] == widget.profile['id'];
  bool get closed => state == 'FINISHED' || state == 'CANCELLED';
  int get seconds =>
      ((atReceipt - clock.elapsedMilliseconds + 999) ~/ 1000).clamp(0, 180);

  @override
  void initState() {
    super.initState();
    synchronize();
    if (!closed && !widget.demonstration) connect();
    timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted && state == 'ACTIVE') setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    disconnect();
    super.dispose();
  }

  void synchronize() {
    final deadline = room['deadline'] as String?;
    atReceipt = deadline == null
        ? 0
        : DateTime.parse(deadline)
              .difference(DateTime.parse(room['serverTime'] as String))
              .inMilliseconds;
    clock
      ..reset()
      ..start();
  }

  void apply(Json update, {bool resyncClock = false}) {
    if (!mounted || (update['revision'] as int) < (room['revision'] as int)) {
      return;
    }
    setState(() {
      if (update['questionIndex'] != room['questionIndex']) {
        selected.clear();
        answered = false;
      }
      if (update['revision'] != room['revision'] || resyncClock) {
        room = update;
        synchronize();
      }
    });
    if (closed) disconnect();
  }

  void disconnect() {
    retry?.cancel();
    watchdog?.cancel();
    final socket = channel;
    channel = null;
    subscription?.cancel();
    socket?.sink.close();
  }

  void reconnect(WebSocketChannel old) {
    if (!mounted || channel != old) return;
    final denied = old.closeCode == 1008;
    disconnect();
    setState(() {
      connection = denied
          ? _RoomConnection.denied
          : _RoomConnection.reconnecting;
    });
    if (!closed && !denied) retry = Timer(const Duration(seconds: 2), connect);
  }

  Future<void> connect() async {
    if (!mounted || closed) return;
    final socket = widget.api.socket();
    channel = socket;
    var subscriptionSent = false;
    watchConnection(socket, const Duration(seconds: 15));
    subscription = socket.stream.listen(
      (message) {
        if (channel != socket || !subscriptionSent || message is! String) {
          return;
        }
        final Object? data;
        try {
          data = jsonDecode(message);
        } on FormatException {
          return;
        }
        if (data is! Json) return;
        if (data['type'] == 'heartbeat' &&
            connection == _RoomConnection.synchronized) {
          watchConnection(socket, const Duration(seconds: 45));
        }
        if (data['type'] != 'room' || data['room'] is! Json) return;
        final update = data['room'] as Json;
        if (update['id'] != id ||
            update['revision'] is! int ||
            update['state'] is! String ||
            update['leaderboard'] is! List) {
          return;
        }
        watchConnection(socket, const Duration(seconds: 45));
        final firstSnapshot = connection != _RoomConnection.synchronized;
        if (firstSnapshot) {
          setState(() => connection = _RoomConnection.synchronized);
        }
        apply(update, resyncClock: firstSnapshot);
      },
      onDone: () => reconnect(socket),
      onError: (Object error) => reconnect(socket),
    );
    try {
      await socket.ready;
      if (mounted && channel == socket) {
        subscriptionSent = true;
        socket.sink.add(jsonEncode({'roomId': id, 'token': widget.api.token}));
      }
    } catch (_) {
      reconnect(socket);
    }
  }

  void watchConnection(WebSocketChannel socket, Duration timeout) {
    watchdog?.cancel();
    watchdog = Timer(timeout, () => reconnect(socket));
  }

  Future<void> action(String route) async {
    if (busy) return;
    setState(() => busy = true);
    await perform(
      context,
      () async => apply(await widget.api.post('/live/$id/$route')),
    );
    if (mounted) setState(() => busy = false);
  }

  Future<void> sendAnswer() async {
    if (busy) return;
    setState(() => busy = true);
    final index = room['questionIndex'];
    await perform(context, () async {
      await widget.api.request('POST', '/live/$id/answers', {
        'questionIndex': index,
        'choices': selected.toList(),
      });
      if (mounted && room['questionIndex'] == index) {
        setState(() => answered = true);
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final rows = objects(room['leaderboard']);
    final question = room['question'] as Json?;
    final active = state == 'ACTIVE';
    final provisional = active || state == 'REVEAL';
    final rankCounts = <int, int>{};
    for (final row in rows) {
      rankCounts.update(
        row['rank'] as int,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final hasPoints = rows.any((row) => (row['score'] as int) > 0);
    final scoredLeaders = rows
        .where((row) => (row['score'] as int) > 0)
        .take(3)
        .toList();
    final showPodium =
        scoredLeaders.isNotEmpty &&
        scoredLeaders.every((row) => rankCounts[row['rank']] == 1);
    final provisionalLeaders =
        provisional &&
            showPodium &&
            rows.every((row) => (row['score'] as int) > 0) &&
            rankCounts.length == rows.length
        ? scoredLeaders
        : const <Json>[];
    final duration =
        room['questionSeconds'] as int? ?? (atReceipt / 1000).ceil();
    final me = rows
        .where((row) => row['participantId'] == widget.profile['id'])
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compétition en direct'),
        shape: const Border(bottom: BorderSide(color: border)),
      ),
      body: Board(
        title: '',
        children: [
          _RoomBanner(
            title: room['title'] as String,
            status: widget.demonstration
                ? 'Données de démonstration'
                : active
                ? 'En direct'
                : label(state),
            details: '${rows.length} participant(s)',
            color: active ? mint : lavender,
            action: OutlinedButton.icon(
              onPressed: widget.demonstration ? null : copyCode,
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: Text("Code ${room['code']}"),
            ),
          ),
          if (widget.demonstration)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Aperçu hors ligne. Résultats simulés.'),
            )
          else if (widget.profile['email'] == 'enseignant@demo.quizora.test' ||
              widget.profile['email'] == 'participant@demo.quizora.test')
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Tag('Compte de démonstration'),
              ),
            ),
          if (!widget.demonstration && !closed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  liveRegion: true,
                  child: Tag(
                    switch (connection) {
                      _RoomConnection.connecting => 'Connexion au salon…',
                      _RoomConnection.synchronized => 'Synchronisé',
                      _RoomConnection.reconnecting =>
                        'Connexion perdue. Reconnexion…',
                      _RoomConnection.denied => 'Accès au salon refusé',
                    },
                    icon: connection == _RoomConnection.synchronized
                        ? Icons.sensors
                        : Icons.sensors_off,
                    color: connection == _RoomConnection.synchronized
                        ? mint
                        : gold,
                  ),
                ),
              ),
            ),
          SplitPanels(
            breakpoint: 820,
            main: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state == 'FINISHED') ...[
                  if (showPodium)
                    resultPodium(scoredLeaders)
                  else if (rows.isEmpty)
                    const EmptyState('Aucun classement pour cette compétition.')
                  else
                    Panel(
                      child: Text(
                        hasPoints
                            ? 'Le classement final indique les places partagées.'
                            : 'Aucun point marqué pendant cette compétition.',
                      ),
                    ),
                  if (me != null)
                    MetricTile(
                      'Votre résultat final${hasPoints ? ' · ${rankLabel(me, rankCounts)}' : ''}',
                      "${me['score']} pts",
                      Icons.stars_outlined,
                      color: gold,
                    ),
                ],
                if (state == 'LOBBY') lobby(),
                if (question != null) questionPanel(question, duration, me),
                if (state == 'REVEAL')
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeading(
                          'Manche terminée',
                          icon: Icons.bar_chart_rounded,
                        ),
                        Text(
                          me?['lastPoints'] == null
                              ? 'Les résultats de cette question sont disponibles.'
                              : "+${me!['lastPoints']} points sur cette question.",
                        ),
                      ],
                    ),
                  ),
                if (state == 'CANCELLED')
                  const EmptyState('Cette compétition a été annulée.'),
                if (host && !closed && !widget.demonstration)
                  hostControls(rows),
              ],
            ),
            side: standings(
              rows,
              rankCounts,
              provisionalLeaders,
              hasPoints: hasPoints,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> copyCode() => perform(context, () async {
    await Clipboard.setData(ClipboardData(text: room['code'] as String));
    if (mounted) notice(context, 'Code copié.');
  });

  Widget lobby() => Panel(
    color: accentSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const QuizArtwork('Compétition', height: 103),
        const SizedBox(height: 12),
        const SectionHeading('Salon d’attente', icon: Icons.radar_rounded),
        Text(
          host
              ? 'Partagez le code puis démarrez quand les joueurs sont prêts.'
              : 'La compétition commencera lorsque l’hôte la lancera.',
        ),
      ],
    ),
  );

  Widget hostControls(List<Json> rows) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      if (state == 'LOBBY' || state == 'REVEAL')
        FilledButton.icon(
          icon: const Icon(Icons.play_arrow_rounded),
          onPressed: busy || rows.isEmpty ? null : () => action('next'),
          label: Text(
            state == 'LOBBY'
                ? 'Démarrer'
                : (room['questionIndex'] as int) + 1 == room['totalQuestions']
                ? 'Afficher les résultats finaux'
                : 'Question suivante',
          ),
        ),
      OutlinedButton(
        onPressed: busy ? null : () => action('cancel'),
        child: const Text('Annuler le salon'),
      ),
    ],
  );

  Widget standings(
    List<Json> rows,
    Map<int, int> rankCounts,
    List<Json> provisionalLeaders, {
    required bool hasPoints,
  }) {
    final provisional = state == 'ACTIVE' || state == 'REVEAL';
    final ranked = provisional || state == 'FINISHED';
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(switch (state) {
            'LOBBY' => 'Participants',
            'ACTIVE' || 'REVEAL' => 'Classement provisoire',
            'CANCELLED' => 'Participants',
            _ => 'Classement final',
          }, icon: Icons.leaderboard_outlined),
          if (rows.isEmpty)
            Text(switch (state) {
              'LOBBY' => 'Le salon attend ses participants.',
              'CANCELLED' => 'Aucun participant dans ce salon.',
              _ => 'Aucun participant classé.',
            }),
          if (rows.isNotEmpty && !hasPoints && provisional)
            const Text('Aucun point marqué.'),
          if (provisionalLeaders.isNotEmpty) ...[
            _Podium(rows: provisionalLeaders, compact: true),
            const SizedBox(height: 8),
          ],
          for (final row in rows.skip(provisionalLeaders.length))
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              selected: row['participantId'] == widget.profile['id'],
              selectedTileColor: accentSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              leading: AvatarBadge(
                row['name'] as String,
                size: 34,
                color:
                    state == 'FINISHED' &&
                        hasPoints &&
                        row['rank'] == 1 &&
                        rankCounts[1] == 1
                    ? gold
                    : lavender,
              ),
              title: Text(
                row['participantId'] == widget.profile['id']
                    ? "${row['name']} (vous)"
                    : row['name'] as String,
              ),
              subtitle: ranked && hasPoints
                  ? Text(
                      [
                        rankLabel(row, rankCounts),
                        if ((row['lastPoints'] as int? ?? 0) > 0)
                          "+${row['lastPoints']} pts",
                      ].join(' · '),
                    )
                  : null,
              trailing: ranked
                  ? Text(
                      "${row['score']} pts",
                      style: const TextStyle(
                        color: lavender,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  String rankLabel(Json row, Map<int, int> rankCounts) =>
      "Rang ${row['rank']}${rankCounts[row['rank']]! > 1 ? ' ex æquo' : ''}";

  Widget resultPodium(List<Json> rows) => Panel(
    color: accentSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Podium', icon: Icons.emoji_events_outlined),
        _Podium(rows: rows.take(3).toList()),
      ],
    ),
  );

  Widget questionPanel(Json question, int duration, Json? me) {
    final current = (room['questionIndex'] as int) + 1;
    final total = room['totalQuestions'] as int;
    final progress = total > 0 ? current / total : 0.0;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            'Question $current sur $total',
            icon: Icons.bolt_rounded,
            action: me == null
                ? null
                : Tag(
                    "${me['score']} pts",
                    icon: Icons.star_rounded,
                    color: gold,
                  ),
          ),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(10),
                  backgroundColor: border,
                ),
              ),
              const SizedBox(width: 12),
              Text('${(progress * 100).round()} %'),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: border),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  question['prompt'] as String,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800, color: ink),
                ),
              ),
              const SizedBox(width: 12),
              ClockRing(
                time: '$seconds s',
                fraction: duration <= 0 ? 0 : seconds / duration,
                size: 74,
              ),
            ],
          ),
          const SizedBox(height: 20),
          AdaptiveTiles(
            maxColumns: 2,
            minWidth: 260,
            children: [
              for (final (index, value)
                  in (question['choices'] as List).indexed)
                AnswerOption(
                  index: index,
                  selected: selected.contains(index),
                  text: value as String,
                  prominent: true,
                  onTap:
                      widget.demonstration ||
                          host ||
                          answered ||
                          busy ||
                          seconds == 0
                      ? null
                      : () => setState(() {
                          selected.contains(index)
                              ? selected.remove(index)
                              : selected.add(index);
                        }),
                ),
            ],
          ),
          if (!host && !widget.demonstration) ...[
            const Divider(color: border),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: answered || busy || selected.isEmpty || seconds == 0
                    ? null
                    : sendAnswer,
                icon: Icon(
                  answered
                      ? Icons.check_circle_outline_rounded
                      : Icons.send_rounded,
                ),
                label: Text(
                  answered ? 'Réponse enregistrée' : 'Envoyer ma réponse',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoomBanner extends StatelessWidget {
  const _RoomBanner({
    required this.title,
    required this.status,
    required this.details,
    required this.action,
    this.color = lavender,
  });

  final String title;
  final String status;
  final String details;
  final Widget action;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xff4c407b)),
      borderRadius: BorderRadius.circular(20),
      gradient: const LinearGradient(
        colors: [Color(0xff25204e), Color(0xff131931)],
      ),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, size) => Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: size.maxWidth * .63,
                height: double.infinity,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(
                        alpha: size.maxWidth > 650 ? .72 : .30,
                      ),
                    ],
                  ).createShader(rect),
                  child: Image.asset(
                    'assets/quizora-trophy.png',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tag(status, icon: Icons.bolt_rounded, color: color),
              const SizedBox(height: 7),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              Text(details),
              const SizedBox(height: 12),
              action,
            ],
          ),
        ),
      ],
    ),
  );
}

class _Podium extends StatelessWidget {
  const _Podium({required this.rows, this.compact = false});
  final List<Json> rows;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final order = [
      if (rows.length > 1) rows[1],
      rows.first,
      if (rows.length > 2) rows[2],
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final row in order)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
                  child: _PodiumPlace(row: row, compact: compact),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({required this.row, required this.compact});
  final Json row;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rank = row['rank'] as int;
    final tint = switch (rank) {
      1 => gold,
      2 => const Color(0xffb9cfff),
      _ => const Color(0xffffac8c),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rank == 1 && !compact)
          Icon(
            Icons.emoji_events_rounded,
            color: tint,
            size: compact ? 24 : 38,
          ),
        const SizedBox(height: 4),
        AvatarBadge(
          row['name'] as String,
          color: tint,
          size: compact ? 38 : 58,
        ),
        const SizedBox(height: 7),
        Text(
          row['name'] as String,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ink,
            fontWeight: FontWeight.w700,
            fontSize: compact ? 12 : 15,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          "${row['score']} pts",
          style: TextStyle(color: tint, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          height:
              (compact ? 23.0 : 42.0) +
              (rank == 1
                  ? 19
                  : rank == 2
                  ? 9
                  : 0),
          constraints: const BoxConstraints(maxWidth: 160),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(12),
              bottom: Radius.circular(4),
            ),
            border: Border.all(color: tint.withValues(alpha: .68)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tint.withValues(alpha: .40),
                tint.withValues(alpha: .08),
              ],
            ),
            boxShadow: [
              BoxShadow(color: tint.withValues(alpha: .13), blurRadius: 17),
            ],
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              color: tint,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 16 : 23,
            ),
          ),
        ),
      ],
    );
  }
}
