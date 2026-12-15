import 'package:flutter/material.dart';

import 'api.dart';
import 'components.dart';
import 'quiz_preview.dart';
import 'ui.dart';

class EditableQuestion {
  EditableQuestion([Json? data])
    : prompt = TextEditingController(text: data?['prompt'] as String?),
      points = TextEditingController(text: (data?['points'] ?? 1).toString()),
      type = data?['type'] as String? ?? 'MCQ',
      choices = [
        for (final choice in (data?['choices'] as List?) ?? ['', ''])
          TextEditingController(text: choice as String),
      ],
      correct = ((data?['correct'] as List?)?.cast<int>() ?? const <int>[])
          .toSet();

  final TextEditingController prompt;
  final TextEditingController points;
  String type;
  final List<TextEditingController> choices;
  Set<int> correct;

  void removeChoice(int index) {
    choices.removeAt(index).dispose();
    correct = {
      for (final value in correct)
        if (value != index) value > index ? value - 1 : value,
    };
  }

  Json toJson() => {
    'prompt': prompt.text.trim(),
    'type': type,
    'points': int.tryParse(points.text) ?? 0,
    'choices': type == 'MCQ'
        ? choices.map((choice) => choice.text.trim()).toList()
        : <String>[],
    'correct': type == 'MCQ' ? correct.toList() : <int>[],
  };

  void dispose() {
    prompt.dispose();
    points.dispose();
    for (final choice in choices) {
      choice.dispose();
    }
  }
}

class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.api, this.draft});
  final QuizoraApi api;
  final Json? draft;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final form = GlobalKey<FormState>();
  late final Json initial = widget.draft?['content'] as Json? ?? {};
  late final title = TextEditingController(text: initial['title'] as String?);
  late final subject = TextEditingController(
    text: initial['subject'] as String?,
  );
  late final description = TextEditingController(
    text: initial['description'] as String?,
  );
  late final duration = TextEditingController(
    text: (initial['durationSeconds'] ?? 120).toString(),
  );
  late final attempts = TextEditingController(
    text: (initial['maxAttempts'] ?? 3).toString(),
  );
  late String difficulty = initial['difficulty'] as String? ?? 'EASY';
  late String visibility = initial['visibility'] as String? ?? 'PUBLIC';
  late final questions = [
    for (final data in objects(initial['questions'] ?? []))
      EditableQuestion(data),
  ];
  final collapsed = <EditableQuestion>{};
  String? draftId;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    draftId = widget.draft?['id'] as String?;
    collapsed.addAll(questions.skip(1));
  }

  @override
  void dispose() {
    for (final field in [title, subject, description, duration, attempts]) {
      field.dispose();
    }
    for (final question in questions) {
      question.dispose();
    }
    super.dispose();
  }

  Future<void> save({required bool publish}) async {
    if (busy) return;
    if (!form.currentState!.validate()) {
      setState(collapsed.clear);
      return;
    }
    setState(() => busy = true);
    await perform(context, () async {
      final body = {
        'title': title.text.trim(),
        'subject': subject.text.trim(),
        'description': description.text.trim(),
        'difficulty': difficulty,
        'visibility': visibility,
        'durationSeconds': int.tryParse(duration.text) ?? 0,
        'maxAttempts': int.tryParse(attempts.text) ?? 0,
        'questions': questions.map((question) => question.toJson()).toList(),
      };
      final saved = draftId == null
          ? await widget.api.post('/quizzes', body)
          : await widget.api.put('/quizzes/$draftId', body);
      draftId = saved['id'] as String;
      if (publish) await widget.api.post('/quizzes/$draftId/publication');
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => busy = false);
  }

  Future<void> preview() => showDialog<void>(
    context: context,
    builder: (_) => QuizPreview(
      title: title.text.trim(),
      subject: subject.text.trim(),
      questions: questions.map((question) => question.toJson()).toList(),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Studio / Éditeur'),
      shape: const Border(bottom: BorderSide(color: border)),
    ),
    bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : DecoratedBox(
            decoration: const BoxDecoration(
              color: surface,
              border: Border(top: BorderSide(color: border)),
            ),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy ? null : preview,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Aperçu'),
                  ),
                  OutlinedButton(
                    onPressed: busy ? null : () => save(publish: false),
                    child: const Text('Enregistrer'),
                  ),
                  FilledButton.icon(
                    onPressed: busy ? null : () => save(publish: true),
                    icon: const Icon(Icons.rocket_launch_outlined),
                    label: const Text('Enregistrer et publier'),
                  ),
                ],
              ),
            ),
          ),
    body: Form(
      key: form,
      child: Board(
        title: widget.draft == null ? 'Créer un quiz' : 'Modifier le quiz',
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (busy) const LinearProgressIndicator(),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1150;
              final split = constraints.maxWidth >= 720;
              final details = quizDetails();
              final settings = quizSettings();
              final questionList = questionListPanel();
              if (!split) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [details, settings, questionList],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: wide ? 7 : 6,
                    child: Column(children: [details, questionList]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: settings),
                  if (wide) ...[
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 4,
                      child: Panel(
                        child: QuizPreview(
                          inline: true,
                          title: title.text.trim(),
                          subject: subject.text.trim(),
                          questions: questions
                              .map((item) => item.toJson())
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  Widget quizDetails() => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          'Informations générales',
          icon: Icons.info_outline,
        ),
        field(title, 'Titre', 120),
        field(subject, 'Sujet', 80),
        dropdown('Difficulté', difficulty, [
          'EASY',
          'MEDIUM',
          'HARD',
        ], (value) => difficulty = value),
        const SizedBox(height: 10),
        field(description, 'Description', 2000, required: false, lines: 2),
      ],
    ),
  );

  Widget quizSettings() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(
              'Configuration du quiz',
              icon: Icons.tune_rounded,
            ),
            number(duration, 'Durée du quiz (secondes)', 10, 7200),
            const SizedBox(height: 12),
            number(attempts, 'Nombre de tentatives', 1, 50),
          ],
        ),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(
              'Publication et partage',
              icon: Icons.link_rounded,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in ['PRIVATE', 'PUBLIC'])
                  ChoiceChip(
                    label: Text(label(value)),
                    avatar: Icon(
                      value == 'PRIVATE' ? Icons.lock_outline : Icons.public,
                      size: 16,
                    ),
                    selected: visibility == value,
                    onSelected: busy
                        ? null
                        : (_) => setState(() => visibility = value),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              visibility == 'PUBLIC'
                  ? 'Le quiz publié apparaît dans la bibliothèque.'
                  : 'Le quiz publié s’ouvre via un lien ou un code de partage.',
            ),
            if (widget.draft?['published'] == true) ...[
              const SizedBox(height: 12),
              SelectableText("Code ${widget.draft!['shareCode']}"),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => showQuizShare(
                  context,
                  widget.api,
                  widget.draft!['shareCode'] as String,
                ),
                icon: const Icon(Icons.ios_share_outlined),
                label: const Text('Partager la version publiée'),
              ),
            ],
          ],
        ),
      ),
    ],
  );

  Widget questionListPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(
        'Questions (${questions.length})',
        icon: Icons.quiz_outlined,
        action: FilledButton.tonalIcon(
          onPressed: busy || questions.length >= 100
              ? null
              : () => setState(() => questions.add(EditableQuestion())),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter une question'),
        ),
      ),
      if (questions.isEmpty)
        const EmptyState(
          'Ajoutez une question pour publier le quiz.',
          icon: Icons.add_circle_outline,
        ),
      for (final (index, question) in questions.indexed)
        questionCard(index, question),
    ],
  );

  Widget questionCard(int index, EditableQuestion question) {
    final folded = collapsed.contains(question);
    return Panel(
      key: ObjectKey(question),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Tag('Question ${index + 1}', icon: Icons.quiz_outlined),
              const SizedBox(width: 7),
              Tag(
                question.type == 'MCQ' ? 'QCM' : 'Réponse ouverte',
                color: mint,
              ),
              IconButton(
                tooltip: folded ? 'Déplier la question' : 'Replier la question',
                onPressed: () => setState(
                  () => folded
                      ? collapsed.remove(question)
                      : collapsed.add(question),
                ),
                icon: Icon(folded ? Icons.expand_more : Icons.expand_less),
              ),
              IconButton(
                tooltip: 'Monter',
                onPressed: busy || index == 0 ? null : () => move(index, -1),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: 'Descendre',
                onPressed: busy || index == questions.length - 1
                    ? null
                    : () => move(index, 1),
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                tooltip: 'Supprimer la question',
                onPressed: busy
                    ? null
                    : () => setState(() {
                        collapsed.remove(question);
                        questions.removeAt(index).dispose();
                      }),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          if (folded)
            Text(
              question.prompt.text.isEmpty
                  ? 'Énoncé à compléter'
                  : question.prompt.text,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ExcludeFocus(
            excluding: folded,
            child: Offstage(
              offstage: folded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field(question.prompt, 'Énoncé', 1500, lines: 2),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 210,
                        child: dropdown(
                          'Type',
                          question.type,
                          ['MCQ', 'OPEN'],
                          (value) {
                            question.type = value;
                            if (value == 'MCQ' && question.choices.isEmpty) {
                              question.choices.addAll([
                                TextEditingController(),
                                TextEditingController(),
                              ]);
                            }
                          },
                        ),
                      ),
                      SizedBox(
                        width: 115,
                        child: number(question.points, 'Points', 1, 100),
                      ),
                    ],
                  ),
                  if (question.type == 'MCQ') ...[
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text('Cochez chaque bonne réponse.'),
                    ),
                    for (final (i, control) in question.choices.indexed)
                      Row(
                        key: ObjectKey(control),
                        children: [
                          Checkbox(
                            value: question.correct.contains(i),
                            semanticLabel: 'Choix ${i + 1} correct',
                            onChanged: busy
                                ? null
                                : (checked) => setState(() {
                                    checked!
                                        ? question.correct.add(i)
                                        : question.correct.remove(i);
                                  }),
                          ),
                          Expanded(
                            child: field(control, 'Choix ${i + 1}', 500),
                          ),
                          IconButton(
                            tooltip: 'Retirer le choix',
                            onPressed: busy || question.choices.length <= 2
                                ? null
                                : () =>
                                      setState(() => question.removeChoice(i)),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: busy || question.choices.length >= 8
                            ? null
                            : () => setState(
                                () => question.choices.add(
                                  TextEditingController(),
                                ),
                              ),
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter un choix'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void move(int index, int step) => setState(() {
    final question = questions.removeAt(index);
    questions.insert(index + step, question);
  });

  Widget dropdown(
    String title,
    String value,
    List<String> options,
    ValueChanged<String> changed,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: title),
    items: [
      for (final item in options)
        DropdownMenuItem(
          value: item,
          child: Text(
            item == 'MCQ'
                ? 'QCM'
                : item == 'OPEN'
                ? 'Question ouverte'
                : label(item),
          ),
        ),
    ],
    onChanged: busy ? null : (value) => setState(() => changed(value!)),
  );

  Widget field(
    TextEditingController controller,
    String title,
    int max, {
    bool required = true,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      key: ValueKey(title),
      controller: controller,
      onChanged: (_) => setState(() {}),
      enabled: !busy,
      maxLines: lines,
      maxLength: max,
      decoration: InputDecoration(labelText: title, counterText: ''),
      validator: (value) =>
          required && value!.trim().isEmpty ? 'Champ requis' : null,
    ),
  );

  Widget number(
    TextEditingController controller,
    String title,
    int min,
    int max,
  ) => TextFormField(
    controller: controller,
    enabled: !busy,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(labelText: title),
    validator: (value) {
      final number = int.tryParse(value ?? '');
      return number == null || number < min || number > max
          ? 'Entre $min et $max'
          : null;
    },
  );
}
