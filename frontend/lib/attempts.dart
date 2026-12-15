import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'components.dart';
import 'ui.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key, required this.api});
  final QuizoraApi api;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  late var items = fetch();

  Future<List<List<Json>>> fetch() => Future.wait([
    widget.api.list('/assignments'),
    widget.api.list('/attempts'),
  ]);

  void refresh() => setState(() {
    items = fetch();
  });

  Future<void> open(Json item, {required bool assignment}) async {
    await perform(context, () async {
      final view = assignment
          ? await widget.api.post("/quizzes/${item['quizId']}/attempts", {
              'assignmentId': item['id'],
            })
          : await widget.api.get("/attempts/${item['id']}");
      if (!mounted) return;
      await openPage(context, AttemptPage(api: widget.api, initial: view));
      if (mounted) refresh();
    });
  }

  @override
  Widget build(BuildContext context) => Board(
    title: 'Mon activité',
    caption: 'Retrouvez vos devoirs et les résultats de vos tentatives.',
    trailing: IconButton(
      onPressed: refresh,
      tooltip: 'Actualiser',
      icon: const Icon(Icons.refresh),
    ),
    children: [
      AsyncContent(
        future: items,
        onRetry: refresh,
        builder: (data) => [
          const SectionHeading(
            'Quiz assignés',
            icon: Icons.assignment_outlined,
          ),
          const SizedBox(height: 8),
          if (data[0].isEmpty) const EmptyState('Aucun quiz assigné.'),
          for (final item in data[0])
            Panel(
              child: ListTile(
                leading: const Icon(Icons.assignment_outlined, color: violet),
                title: Text(item['title'] as String),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(item, assignment: true),
              ),
            ),
          const SizedBox(height: 12),
          const SectionHeading('Historique', icon: Icons.history_rounded),
          const SizedBox(height: 8),
          if (data[1].isEmpty)
            const EmptyState('Vos tentatives apparaîtront ici.'),
          for (final item in data[1])
            Panel(
              child: ListTile(
                leading: const Icon(Icons.history, color: violet),
                title: Text(item['title'] as String),
                subtitle: Text(
                  [
                    scoreLabel(item),
                    activityDate(item),
                  ].where((value) => value.isNotEmpty).join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(item, assignment: false),
              ),
            ),
        ],
      ),
    ],
  );
}

class AttemptPage extends StatefulWidget {
  const AttemptPage({
    super.key,
    required this.api,
    required this.initial,
    this.review = false,
  });
  final QuizoraApi api;
  final Json initial;
  final bool review;

  @override
  State<AttemptPage> createState() => _AttemptPageState();
}

class _AttemptPageState extends State<AttemptPage> {
  late Json view = widget.initial;
  final openText = TextEditingController();
  final selected = <int>{};
  Timer? timer;
  final clock = Stopwatch();
  int atReceipt = 0;
  int index = 0;
  bool busy = false;
  bool dirty = false;
  bool expired = false;

  Json get result => view['result'] as Json;
  List<Json> get questions => objects(view['questions']);
  List<Json> get answers => objects(view['answers']);
  String get id => result['id'] as String;
  bool get active => result['status'] == 'ACTIVE';
  int get remaining =>
      (atReceipt - clock.elapsedMilliseconds).clamp(0, 7200000);

  @override
  void initState() {
    super.initState();
    synchronize();
    restore();
    if (active) {
      timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (!mounted || !active) return;
        if (remaining == 0 && !busy && !expired) {
          expired = true;
          update(() => widget.api.get('/attempts/$id'));
        } else {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    openText.dispose();
    super.dispose();
  }

  void synchronize() {
    atReceipt = DateTime.parse(view['deadline'] as String)
        .difference(DateTime.parse(view['serverTime'] as String))
        .inMilliseconds;
    clock
      ..reset()
      ..start();
  }

  void restore() {
    final mark = answers
        .where((answer) => answer['index'] == index)
        .firstOrNull;
    final response = mark?['response'] as Json?;
    openText.text = response?['text'] as String? ?? '';
    selected
      ..clear()
      ..addAll((response?['choices'] as List?)?.cast<int>() ?? const []);
    dirty = false;
  }

  Future<void> update(
    Future<Json> Function() action, {
    bool next = false,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    await perform(context, () async {
      final updated = await action();
      if (mounted) {
        setState(() {
          view = updated;
          synchronize();
          if (next && index < questions.length - 1) index++;
          restore();
        });
      }
    });
    if (mounted) setState(() => busy = false);
  }

  Future<Json> save() {
    final open = questions[index]['type'] == 'OPEN';
    return widget.api.put('/attempts/$id/answers/$index', {
      'choices': open ? <int>[] : selected.toList(),
      if (open) 'text': openText.text,
    });
  }

  Future<void> submit() => update(() async {
    if (dirty && remaining > 0) await save();
    return widget.api.post('/attempts/$id/submit');
  });

  Future<void> grade(Json question) async {
    final input = await showDialog<(int, String)>(
      context: context,
      builder: (_) => GradeDialog(maximum: question['points'] as int),
    );
    if (mounted && input != null) {
      await update(
        () => widget.api.put("/reviews/$id/${question['index']}", {
          'points': input.$1,
          'feedback': input.$2,
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (remaining + 999) ~/ 1000;
    return Scaffold(
      appBar: AppBar(title: Text(widget.review ? 'Correction' : 'Tentative')),
      body: Board(
        title: result['title'] as String,
        trailing: active
            ? ClockRing(
                time:
                    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                fraction: remaining / totalDuration,
              )
            : Tag(
                scoreLabel(result),
                icon: Icons.assessment_outlined,
                color: mint,
              ),
        children: [
          if (active) ...play(),
          if (!active) ...[
            if (result['status'] == 'PENDING_REVIEW')
              const EmptyState('Le score affiché est provisoire.'),
            for (final question in questions) answerCard(question),
          ],
        ],
      ),
    );
  }

  int get totalDuration {
    final started = result['startedAt'] as String?;
    if (started == null) return atReceipt <= 0 ? 1 : atReceipt;
    return DateTime.parse(view['deadline'] as String)
        .difference(DateTime.parse(started))
        .inMilliseconds
        .clamp(1, 7200000);
  }

  List<Widget> play() {
    final question = questions[index];
    final open = question['type'] == 'OPEN';
    return [
      LinearProgressIndicator(value: (index + 1) / questions.length),
      const SizedBox(height: 14),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Tag(
                  'Question ${index + 1} / ${questions.length}',
                  icon: Icons.quiz_outlined,
                ),
                Tag(open ? 'Réponse ouverte' : 'Choix multiples', color: mint),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              question['prompt'] as String,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (open)
              TextField(
                controller: openText,
                enabled: !busy && remaining > 0,
                maxLines: 5,
                maxLength: 4000,
                decoration: const InputDecoration(labelText: 'Votre réponse'),
                onChanged: (_) => setState(() => dirty = true),
              )
            else
              for (final (i, choice) in (question['choices'] as List).indexed)
                AnswerOption(
                  index: i,
                  selected: selected.contains(i),
                  text: choice as String,
                  onTap: busy || remaining == 0
                      ? null
                      : () => setState(() {
                          selected.contains(i)
                              ? selected.remove(i)
                              : selected.add(i);
                          dirty = true;
                        }),
                ),
          ],
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: busy || dirty || index == 0
                ? null
                : () => setState(() {
                    index--;
                    restore();
                  }),
            child: const Text('Précédente'),
          ),
          FilledButton.tonal(
            onPressed: busy || remaining == 0
                ? null
                : () => update(save, next: true),
            child: Text(
              index + 1 == questions.length
                  ? 'Enregistrer'
                  : 'Enregistrer et continuer',
            ),
          ),
          FilledButton(
            onPressed: busy ? null : submit,
            child: const Text('Terminer'),
          ),
        ],
      ),
    ];
  }

  Widget answerCard(Json question) {
    final mark = answers.firstWhere(
      (answer) => answer['index'] == question['index'],
    );
    final response = mark['response'] as Json;
    final choices = question['choices'] as List;
    final selected = (response['choices'] as List).cast<int>();
    final answer = question['type'] == 'OPEN'
        ? (response['text'] as String? ?? '')
        : selected.map((i) => choices[i]).join(', ');
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question['prompt'] as String,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(answer.trim().isEmpty ? 'Sans réponse' : answer),
          Text(
            mark['points'] == null
                ? 'À corriger'
                : "${mark['points']} / ${question['points']} points",
          ),
          if (mark['feedback'] case final String feedback) Text(feedback),
          if (widget.review && mark['points'] == null)
            TextButton(
              onPressed: busy ? null : () => grade(question),
              child: const Text('Corriger'),
            ),
        ],
      ),
    );
  }
}

class GradeDialog extends StatefulWidget {
  const GradeDialog({super.key, required this.maximum});
  final int maximum;
  @override
  State<GradeDialog> createState() => _GradeDialogState();
}

class _GradeDialogState extends State<GradeDialog> {
  final form = GlobalKey<FormState>();
  final grade = TextEditingController();
  final feedback = TextEditingController();

  @override
  void dispose() {
    grade.dispose();
    feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Noter la réponse'),
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: grade,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Points sur ${widget.maximum}',
            ),
            validator: (value) {
              final points = int.tryParse(value ?? '');
              return points == null || points < 0 || points > widget.maximum
                  ? 'Note invalide'
                  : null;
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: feedback,
            maxLength: 1000,
            decoration: const InputDecoration(labelText: 'Commentaire'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, (int.parse(grade.text), feedback.text));
          }
        },
        child: const Text('Valider'),
      ),
    ],
  );
}

String activityDate(Json row) {
  final timestamp = row['submittedAt'] ?? row['startedAt'];
  if (timestamp is! String) return '';
  final date = DateTime.tryParse(timestamp)?.toLocal();
  if (date == null) return '';
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year} à ${twoDigits(date.hour)}:${twoDigits(date.minute)}';
}
