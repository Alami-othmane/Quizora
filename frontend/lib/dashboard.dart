import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'attempts.dart';
import 'components.dart';
import 'ui.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.api,
    required this.profile,
    required this.authenticate,
    required this.library,
    required this.live,
    required this.activity,
    required this.editProfile,
  });

  final QuizoraApi api;
  final Json? profile;
  final Future<bool> Function() authenticate;
  final VoidCallback library;
  final VoidCallback live;
  final VoidCallback activity;
  final VoidCallback editProfile;

  @override
  State<Dashboard> createState() => _DashboardState();
}

typedef _PersonalActivity = ({List<Json> attempts, List<Json> rooms});

class _DashboardState extends State<Dashboard> {
  late Future<List<Json>> popular = loadPopular();
  Future<_PersonalActivity>? activity;
  Future<List<Json>>? ranking;

  @override
  void initState() {
    super.initState();
    if (widget.profile != null) loadActivity();
  }

  @override
  void didUpdateWidget(covariant Dashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile?['id'] != widget.profile?['id']) {
      activity = null;
      ranking = null;
      if (widget.profile != null) loadActivity();
    }
  }

  Future<List<Json>> loadPopular() =>
      _observe(widget.api.list('/library?popular=true'));

  void loadActivity() {
    final rooms = widget.api.list('/live');
    activity = _observe(
      Future.wait([widget.api.list('/attempts'), rooms])
          .then((data) => (attempts: data[0], rooms: data[1])),
    );
    ranking = _observe(
      rooms.then((sessions) async {
        final latest = sessions
            .where((room) => room['state'] == 'FINISHED')
            .firstOrNull;
        if (latest == null) return <Json>[];
        final details = await widget.api.get("/live/${latest['id']}");
        return objects(details['leaderboard']);
      }),
    );
  }

  Future<T> _observe<T>(Future<T> request) {
    // A dashboard tile can be built later by the scroll view, even if its request has already failed.
    unawaited(request.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
    return request;
  }

  Future<void> start(Json quiz) async {
    if (!await widget.authenticate() || !mounted) return;
    await perform(context, () async {
      final attempt = await widget.api.post(
        "/quizzes/${quiz['id']}/attempts",
        {},
      );
      if (!mounted) return;
      await openPage(context, AttemptPage(api: widget.api, initial: attempt));
      if (mounted && widget.profile != null) setState(loadActivity);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final name = profile?['name'] as String?;
    return Board(
      title: '',
      children: [
        SplitPanels(
          breakpoint: 780,
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Welcome(name: name, library: widget.library, live: widget.live),
              const SizedBox(height: 16),
              if (activity case final Future<_PersonalActivity> personal)
                AsyncContent(
                  future: personal,
                  onRetry: () => setState(loadActivity),
                  builder: (data) {
                    final completed = data.attempts
                        .where((row) => row['status'] == 'COMPLETED')
                        .toList();
                    final total = completed.fold<int>(
                      0,
                      (sum, row) => sum + (row['maxScore'] as int),
                    );
                    final score = completed.fold<int>(
                      0,
                      (sum, row) => sum + (row['score'] as int),
                    );
                    return [
                      AdaptiveTiles(
                        minWidth: 138,
                        children: [
                          MetricTile(
                            'Quiz terminés',
                            '${completed.length}',
                            Icons.task_alt_rounded,
                          ),
                          MetricTile(
                            'Réussite globale',
                            total == 0
                                ? '—'
                                : '${(score * 100 / total).round()} %',
                            Icons.track_changes_rounded,
                            color: mint,
                          ),
                          MetricTile(
                            'Salons rejoints ou animés',
                            '${data.rooms.length}',
                            Icons.bolt_rounded,
                            color: gold,
                          ),
                        ],
                      ),
                    ];
                  },
                ),
              if (profile == null)
                FutureBuilder<List<Json>>(
                  future: popular,
                  builder: (context, snapshot) {
                    final items = snapshot.data?.take(4).toList();
                    if (items == null || items.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    final topics = items.map((item) => item['subject']).toSet();
                    final count = items.fold<int>(
                      0,
                      (sum, item) => sum + (item['questionCount'] as int),
                    );
                    return AdaptiveTiles(
                      minWidth: 138,
                      children: [
                        MetricTile(
                          'Quiz à la une',
                          '${items.length}',
                          Icons.quiz_outlined,
                        ),
                        MetricTile(
                          'Sujets à la une',
                          '${topics.length}',
                          Icons.category_outlined,
                          color: mint,
                        ),
                        MetricTile(
                          'Questions à jouer',
                          '$count',
                          Icons.bolt_rounded,
                          color: gold,
                        ),
                      ],
                    );
                  },
                ),

              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeading(
                      'Quiz populaires',
                      icon: Icons.local_fire_department_outlined,
                      action: TextButton(
                        onPressed: widget.library,
                        child: const Text('Voir la bibliothèque'),
                      ),
                    ),
                    AsyncContent(
                      future: popular,
                      onRetry: () => setState(() {
                        popular = loadPopular();
                      }),
                      builder: (items) => [
                        if (items.isEmpty)
                          const EmptyState('Aucun quiz public disponible.'),
                        AdaptiveTiles(
                          minWidth: 175,
                          maxColumns: items.length.clamp(1, 4),
                          children: [
                            for (final quiz in items.take(4))
                              QuizCard(
                                quiz: quiz,
                                compact: true,
                                onStart: () => start(quiz),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          side: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (name != null)
                          AvatarBadge(name, size: 52)
                        else
                          const Icon(
                            Icons.account_circle_outlined,
                            size: 52,
                            color: lavender,
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name ?? 'Mon profil',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                name == null
                                    ? 'Session visiteur'
                                    : label(profile?['role']),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: name == null
                          ? widget.authenticate
                          : widget.editProfile,
                      child: Text(
                        name == null ? 'Se connecter' : 'Modifier mon profil',
                      ),
                    ),
                  ],
                ),
              ),
              if (ranking case final Future<List<Json>> standings) ...[
                const SectionHeading(
                  'Classement récent',
                  icon: Icons.emoji_events_outlined,
                ),
                AsyncContent(
                  future: standings,
                  onRetry: () => setState(loadActivity),
                  builder: (rows) => [
                    if (rows.isEmpty)
                      const EmptyState('Aucune compétition terminée.'),
                    if (rows.isNotEmpty)
                      Panel(
                        child: Column(
                          children: [
                            for (final row in rows.take(5))
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: AvatarBadge(
                                  row['name'] as String,
                                  size: 30,
                                ),
                                title: Text(row['name'] as String),
                                subtitle: Text('Rang ${row['rank']}'),
                                selected:
                                    row['participantId'] == profile?['id'],
                                selectedTileColor: accentSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                trailing: Text(
                                  "${row['score']} pts",
                                  style: const TextStyle(color: lavender),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              if (activity case final Future<_PersonalActivity> personal) ...[
                SectionHeading(
                  'Activité récente',
                  icon: Icons.history_rounded,
                  action: TextButton(
                    onPressed: widget.activity,
                    child: const Text('Voir l’historique'),
                  ),
                ),
                AsyncContent(
                  future: personal,
                  onRetry: () => setState(loadActivity),
                  builder: (data) => [
                    if (data.attempts.isEmpty)
                      const EmptyState(
                        'Vos tentatives récentes apparaîtront ici.',
                      ),
                    for (final item in data.attempts.take(4))
                      Panel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.history_rounded,
                            color: lavender,
                          ),
                          title: Text(item['title'] as String),
                          subtitle: Text(
                            [
                              scoreLabel(item),
                              activityDate(item),
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: widget.activity,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({
    required this.name,
    required this.library,
    required this.live,
  });
  final String? name;
  final VoidCallback library;
  final VoidCallback live;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 550;
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xff433967)),
          gradient: const LinearGradient(
            colors: [Color(0xff241a46), Color(0xff151732), Color(0xff11132b)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 22,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: size.maxWidth * (wide ? .61 : 1),
                  height: double.infinity,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (rect) => LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: wide ? 1 : .37),
                      ],
                      stops: [wide ? .03 : .35, .92],
                    ).createShader(rect),
                    child: Image.asset(
                      'assets/quizora-trophy.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 30 : 19,
                vertical: wide ? 40 : 26,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: wide ? size.maxWidth * .55 : size.maxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name == null
                          ? 'Bienvenue sur Quizora'
                          : 'Bienvenue, $name',
                      style: wide
                          ? Theme.of(context).textTheme.headlineLarge
                          : Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Relevez un défi, entraînez-vous ou retrouvez votre classe en direct.',
                      style: TextStyle(color: Color(0xffd2cbe8), height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: [
                        FilledButton.icon(
                          onPressed: library,
                          icon: const Icon(Icons.explore_outlined, size: 18),
                          label: const Text('Explorer les quiz'),
                        ),
                        OutlinedButton.icon(
                          onPressed: live,
                          icon: const Icon(Icons.bolt_rounded, size: 18),
                          label: const Text('Rejoindre le direct'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
