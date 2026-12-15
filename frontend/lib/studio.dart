import 'package:flutter/material.dart';

import 'api.dart';
import 'attempts.dart';
import 'assistance.dart';
import 'components.dart';
import 'editor.dart';
import 'groups.dart';
import 'live.dart';
import 'ui.dart';

class Studio extends StatefulWidget {
  const Studio({super.key, required this.api, required this.teacher});
  final QuizoraApi api;
  final bool teacher;

  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  late Future<List<List<Json>>> items = fetch();

  Future<List<List<Json>>> fetch() =>
      Future.wait([widget.api.list('/quizzes'), widget.api.list('/reviews')]);

  void refresh() => setState(() {
    items = fetch();
  });

  Future<void> edit([Json? draft]) async {
    await openPage(context, EditorPage(api: widget.api, draft: draft));
    if (mounted) refresh();
  }

  Future<void> assist(Json draft) async {
    await openPage(context, AssistancePage(api: widget.api, draft: draft));
    if (mounted) refresh();
  }

  Future<void> publish(Json draft) => perform(context, () async {
    final published = draft['published'] == true;
    await widget.api.request(
      published ? 'DELETE' : 'POST',
      "/quizzes/${draft['id']}/publication",
    );
    if (mounted) refresh();
  });

  Future<void> share(Json draft) =>
      showQuizShare(context, widget.api, draft['shareCode'] as String);

  Future<void> host(Json draft) async {
    final seconds = await prompt(
      context,
      'Ouvrir un salon',
      'Secondes par question (5 à 180)',
    );
    if (!mounted || seconds == null) return;
    final duration = int.tryParse(seconds);
    if (duration == null || duration < 5 || duration > 180) {
      notice(context, 'Saisissez une durée comprise entre 5 et 180 secondes.');
      return;
    }
    await perform(context, () async {
      final profile = await widget.api.get('/profile');
      final room = await widget.api.post('/live', {
        'quizId': draft['id'],
        'questionSeconds': duration,
      });
      if (mounted) {
        await openPage(
          context,
          RoomPage(api: widget.api, profile: profile, initial: room),
        );
      }
    });
  }

  Future<void> review(Json row) => perform(context, () async {
    final result = row['result'] as Json;
    final view = await widget.api.get("/reviews/${result['id']}");
    if (!mounted) return;
    await openPage(
      context,
      AttemptPage(api: widget.api, initial: view, review: true),
    );
    if (mounted) refresh();
  });

  @override
  Widget build(BuildContext context) => Board(
    title: 'Studio',
    caption: 'Créez vos quiz et suivez les réponses.',
    trailing: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (widget.teacher)
          OutlinedButton.icon(
            onPressed: () => openPage(context, GroupsPage(api: widget.api)),
            icon: const Icon(Icons.groups_outlined),
            label: const Text('Groupes'),
          ),
        FilledButton.icon(
          onPressed: () => edit(),
          icon: const Icon(Icons.add),
          label: const Text('Nouveau quiz'),
        ),
      ],
    ),
    children: [
      AsyncContent(
        future: items,
        onRetry: refresh,
        builder: (data) => [
          AdaptiveTiles(
            children: [
              MetricTile(
                'Quiz dans le studio',
                '${data[0].length}',
                Icons.collections_bookmark_outlined,
              ),
              MetricTile(
                'Publications',
                '${data[0].where((draft) => draft['published'] == true).length}',
                Icons.public_rounded,
                color: mint,
              ),
              MetricTile(
                'Copies à corriger',
                '${data[1].length}',
                Icons.fact_check_outlined,
                color: gold,
              ),
            ],
          ),
          SplitPanels(
            breakpoint: 900,
            main: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeading(
                  'Mes quiz',
                  icon: Icons.dashboard_customize_outlined,
                ),
                if (data[0].isEmpty)
                  const EmptyState('Créez votre premier quiz.'),
                AdaptiveTiles(
                  minWidth: 300,
                  maxColumns: 2,
                  children: [for (final draft in data[0]) draftCard(draft)],
                ),
              ],
            ),
            side: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeading(
                  'Réponses à corriger',
                  icon: Icons.fact_check_outlined,
                ),
                if (data[1].isEmpty)
                  const EmptyState(
                    'Aucune correction en attente.',
                    icon: Icons.fact_check_outlined,
                  ),
                for (final row in data[1])
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text((row['result'] as Json)['title'] as String),
                      subtitle: Text(row['participant'] as String),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => review(row),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ],
  );

  Widget draftCard(Json draft) {
    final data = draft['content'] as Json;
    final published = draft['published'] == true;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuizArtwork(
            data['subject'] as String,
            title: data['title'] as String,
            height: 110,
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              Tag(
                published ? 'Publié' : 'Brouillon',
                color: published ? mint : gold,
              ),
              Tag(
                label(data['visibility']),
                icon: data['visibility'] == 'PRIVATE'
                    ? Icons.lock_outline
                    : Icons.public,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            data['title'] as String,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 5),
          Text(
            "${data['subject']} · ${objects(data['questions']).length} question(s)",
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              FilledButton.tonal(
                onPressed: () => edit(draft),
                child: const Text('Modifier'),
              ),
              OutlinedButton(
                onPressed: () => publish(draft),
                child: Text(published ? 'Dépublier' : 'Publier'),
              ),
              TextButton(
                onPressed: () => assist(draft),
                child: const Text('Importer ou générer'),
              ),
              if (published) ...[
                TextButton(
                  onPressed: () => share(draft),
                  child: const Text('Partager'),
                ),
                TextButton(
                  onPressed: () => host(draft),
                  child: const Text('Ouvrir un salon'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
