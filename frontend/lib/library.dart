import 'package:flutter/material.dart';

import 'api.dart';
import 'attempts.dart';
import 'components.dart';
import 'ui.dart';

class Library extends StatefulWidget {
  const Library({
    super.key,
    required this.api,
    required this.authenticate,
    this.shareCode,
  });
  final QuizoraApi api;
  final Future<bool> Function() authenticate;
  final String? shareCode;

  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  final search = TextEditingController();
  final subject = TextEditingController();
  String? difficulty;
  String? sharedCode;
  bool popular = false;
  int page = 0;
  late Future<List<Json>> items;

  @override
  void initState() {
    super.initState();
    sharedCode = widget.shareCode;
    items = fetch();
  }

  @override
  void dispose() {
    search.dispose();
    subject.dispose();
    super.dispose();
  }

  Future<List<Json>> fetch() async {
    if (sharedCode case final String code) {
      return [
        await widget.api.get('/library/share/${Uri.encodeComponent(code)}'),
      ];
    }
    final query = Uri(
      queryParameters: {
        'q': search.text.trim(),
        'subject': subject.text.trim(),
        'difficulty': ?difficulty,
        'popular': popular.toString(),
        'page': page.toString(),
      },
    ).query;
    return widget.api.list('/library?$query');
  }

  void refresh({int? nextPage}) => setState(() {
    page = nextPage ?? page;
    items = fetch();
  });

  Future<void> accessCode() async {
    final code = await prompt(
      context,
      'Ouvrir un quiz partagé',
      'Code du quiz',
    );
    if (mounted && code != null) {
      sharedCode = code;
      refresh(nextPage: 0);
    }
  }

  Future<void> start(Json quiz) async {
    if (!await widget.authenticate() || !mounted) return;
    await perform(context, () async {
      final id = quiz['id'];
      final attempt = await widget.api.post('/quizzes/$id/attempts', {
        if (sharedCode != null) 'code': sharedCode,
      });
      if (mounted) {
        await openPage(context, AttemptPage(api: widget.api, initial: attempt));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Board(
    title: 'Bibliothèque',
    caption: 'Explorez les quiz par sujet, difficulté ou popularité.',
    trailing: OutlinedButton.icon(
      onPressed: accessCode,
      icon: const Icon(Icons.key_rounded),
      label: const Text('Saisir un code'),
    ),
    children: [
      if (sharedCode != null)
        const Panel(
          color: accentSurface,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.link_rounded, color: lavender),
            title: Text('Quiz partagé'),
            subtitle: Text('Consultez les règles avant de commencer.'),
          ),
        ),
      if (sharedCode != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              sharedCode = null;
              refresh(nextPage: 0);
            },
            icon: const Icon(Icons.arrow_back),
            label: const Text('Tous les quiz'),
          ),
        )
      else
        Panel(
          child: LayoutBuilder(
            builder: (context, size) => Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: size.maxWidth < 500 ? size.maxWidth : 230,
                  child: TextField(
                    controller: search,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      labelText: 'Titre ou sujet',
                    ),
                    onSubmitted: (_) => refresh(nextPage: 0),
                  ),
                ),
                SizedBox(
                  width: size.maxWidth < 500 ? size.maxWidth * .46 : 140,
                  child: TextField(
                    controller: subject,
                    decoration: const InputDecoration(labelText: 'Sujet'),
                    onSubmitted: (_) => refresh(nextPage: 0),
                  ),
                ),
                DropdownButton<String>(
                  value: difficulty ?? '',
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Toute difficulté'),
                    ),
                    ...['EASY', 'MEDIUM', 'HARD'].map(option),
                  ],
                  onChanged: (value) {
                    difficulty = value == '' ? null : value;
                    refresh(nextPage: 0);
                  },
                ),
                FilterChip(
                  label: const Text('Populaires'),
                  selected: popular,
                  onSelected: (value) {
                    popular = value;
                    refresh(nextPage: 0);
                  },
                ),
                FilledButton(
                  onPressed: () => refresh(nextPage: 0),
                  child: const Text('Rechercher'),
                ),
              ],
            ),
          ),
        ),
      AsyncContent(
        future: items,
        onRetry: refresh,
        builder: (quizzes) => [
          if (quizzes.isEmpty)
            const EmptyState('Aucun quiz ne correspond à votre recherche.'),
          if (quizzes.isNotEmpty && sharedCode == null)
            SectionHeading(
              'Quiz disponibles',
              icon: Icons.collections_bookmark_outlined,
            ),
          AdaptiveTiles(
            minWidth: 238,
            maxColumns: 4,
            children: [
              for (final quiz in quizzes)
                QuizCard(quiz: quiz, onStart: () => start(quiz)),
            ],
          ),
          if (sharedCode == null && (page > 0 || quizzes.length == 30))
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Page précédente',
                  onPressed: page == 0
                      ? null
                      : () => refresh(nextPage: page - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Page ${page + 1}'),
                IconButton(
                  tooltip: 'Page suivante',
                  onPressed: quizzes.length < 30
                      ? null
                      : () => refresh(nextPage: page + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ),
    ],
  );
}
