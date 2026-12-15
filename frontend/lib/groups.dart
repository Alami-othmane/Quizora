import 'package:flutter/material.dart';

import 'api.dart';
import 'components.dart';
import 'ui.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key, required this.api});
  final QuizoraApi api;

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  late var items = widget.api.list('/groups');

  void refresh() => setState(() {
    items = widget.api.list('/groups');
  });

  Future<void> create() async {
    final name = await prompt(context, 'Créer un groupe', 'Nom du groupe');
    if (!mounted || name == null) return;
    await perform(context, () async {
      await widget.api.post('/groups', {'name': name});
      if (mounted) refresh();
    });
  }

  Future<void> group(Json group) async {
    await openPage(context, GroupPage(api: widget.api, initial: group));
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Espace enseignant')),
    body: Board(
      title: 'Mes groupes',
      caption: 'Gérez vos classes, les quiz assignés et les résultats.',
      trailing: FilledButton.icon(
        onPressed: create,
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('Nouveau groupe'),
      ),
      children: [
        AsyncContent(
          future: items,
          onRetry: refresh,
          builder: (groups) => [
            if (groups.isEmpty) const EmptyState('Aucun groupe créé.'),
            for (final item in groups)
              Panel(
                child: ListTile(
                  title: Text(item['name'] as String),
                  subtitle: Text(
                    "${(item['members'] as List).length} membre(s)",
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => group(item),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class GroupPage extends StatefulWidget {
  const GroupPage({super.key, required this.api, required this.initial});
  final QuizoraApi api;
  final Json initial;

  @override
  State<GroupPage> createState() => _GroupPageState();
}

class _GroupPageState extends State<GroupPage> {
  late Json group = widget.initial;
  String get id => group['id'] as String;
  late var results = fetch();
  bool busy = false;

  Future<List<Json>> fetch() => widget.api.list('/groups/$id/results');
  void refresh() => setState(() {
    results = fetch();
  });

  Future<void> change(String route, Json body) async {
    if (busy) return;
    setState(() => busy = true);
    await perform(context, () async {
      final updated = await widget.api.post('/groups/$id/$route', body);
      if (mounted) setState(() => group = updated);
    });
    if (mounted) setState(() => busy = false);
  }

  Future<void> addMember() async {
    final email = await prompt(
      context,
      'Ajouter un membre',
      'Adresse e-mail du compte',
    );
    if (mounted && email != null) await change('members', {'email': email});
  }

  Future<void> assign() => perform(context, () async {
    final published = (await widget.api.list('/quizzes'))
        .where((quiz) => quiz['published'] == true)
        .toList();
    if (!mounted) return;
    if (published.isEmpty) {
      notice(
        context,
        'Publiez un quiz dans le Studio pour pouvoir l’assigner.',
      );
      return;
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('Choisir un quiz publié'),
        children: [
          for (final quiz in published)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, quiz['id']),
              child: Text((quiz['content'] as Json)['title'] as String),
            ),
        ],
      ),
    );
    if (mounted && selected != null) {
      await change('assignments', {'quizId': selected});
    }
  });

  Future<void> export() => perform(context, () async {
    final bytes = await widget.api.download('/groups/$id/results.csv');
    if (!mounted) return;
    await exportFile(context, bytes, 'quizora-resultats.csv', 'text/csv');
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Espace enseignant / Groupes')),
    body: Board(
      title: group['name'] as String,
      trailing: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: busy ? null : addMember,
            child: const Text('Ajouter un membre'),
          ),
          FilledButton(
            onPressed: busy ? null : assign,
            child: const Text('Assigner un quiz'),
          ),
        ],
      ),
      children: [
        AdaptiveTiles(
          maxColumns: 2,
          minWidth: 250,
          children: [
            MetricTile(
              'Membres',
              '${objects(group['members']).length}',
              Icons.group_outlined,
            ),
            MetricTile(
              'Quiz assignés',
              '${objects(group['assignments']).length}',
              Icons.assignment_outlined,
              color: mint,
            ),
          ],
        ),
        AdaptiveTiles(
          maxColumns: 2,
          minWidth: 310,
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeading('Membres', icon: Icons.people_outline),
                  if (objects(group['members']).isEmpty)
                    const Text('Aucun membre.'),
                  for (final member in objects(group['members']))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: AvatarBadge(member['name'] as String, size: 33),
                      title: Text(member['name'] as String),
                      subtitle: Text(member['email'] as String),
                    ),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeading(
                    'Quiz assignés',
                    icon: Icons.assignment_outlined,
                  ),
                  if (objects(group['assignments']).isEmpty)
                    const Text('Aucun quiz assigné.'),
                  for (final assignment in objects(group['assignments']))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.quiz_outlined, color: lavender),
                      title: Text(assignment['title'] as String),
                    ),
                ],
              ),
            ),
          ],
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text('Résultats', style: Theme.of(context).textTheme.titleLarge),
            IconButton(
              onPressed: refresh,
              tooltip: 'Actualiser',
              icon: const Icon(Icons.refresh),
            ),
            OutlinedButton.icon(
              onPressed: export,
              icon: const Icon(Icons.download_outlined),
              label: const Text('Exporter CSV'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AsyncContent(
          future: results,
          onRetry: refresh,
          builder: (data) => [
            if (data.isEmpty) const EmptyState('Aucune tentative soumise.'),
            for (final row in data)
              Panel(
                child: ListTile(
                  title: Text(row['participant'] as String),
                  subtitle: Text((row['result'] as Json)['title'] as String),
                  trailing: Text(scoreLabel(row['result'] as Json)),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
