import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'components.dart';
import 'ui.dart';

const excelMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

class AssistancePage extends StatefulWidget {
  const AssistancePage({super.key, required this.api, required this.draft});
  final QuizoraApi api;
  final Json draft;

  @override
  State<AssistancePage> createState() => _AssistancePageState();
}

class _AssistancePageState extends State<AssistancePage> {
  late var capability = widget.api.get('/assistance');
  final theme = TextEditingController();
  Json? preview;
  List<Json> questions = [];
  bool busy = false;
  int count = 3;
  String language = 'fr';
  String difficulty = 'MEDIUM';

  @override
  void dispose() {
    theme.dispose();
    super.dispose();
  }

  Future<void> run(Future<Json?> Function() job) async {
    if (busy) return;
    setState(() => busy = true);
    await perform(context, () async {
      final response = await job();
      if (mounted && response != null) {
        setState(() {
          preview = response;
          questions = objects(response['questions']).toList();
        });
      }
    });
    if (mounted) setState(() => busy = false);
  }

  Future<void> pick({required bool pdf}) => run(() async {
    final file = await openFile(
      acceptedTypeGroups: [
        pdf
            ? const XTypeGroup(
                label: 'PDF',
                extensions: ['pdf'],
                mimeTypes: ['application/pdf'],
              )
            : const XTypeGroup(
                label: 'Excel',
                extensions: ['xlsx'],
                mimeTypes: [excelMime],
              ),
      ],
    );
    if (file == null) return null;
    if (await file.length() > 5 * 1024 * 1024) {
      throw const ApiError('Le fichier doit peser au plus 5 Mio.');
    }
    return widget.api.upload(
      pdf ? '/assistance/ai/pdf' : '/assistance/excel/preview',
      contents: await file.readAsBytes(),
      filename: file.name,
      fields: pdf
          ? {
              'count': count.toString(),
              'language': language,
              'difficulty': difficulty,
            }
          : const {},
    );
  });

  Future<void> generate() async {
    final text = theme.text.trim();
    if (text.isEmpty) {
      notice(context, 'Indiquez un thème de génération.');
      return;
    }
    await run(
      () => widget.api.post('/assistance/ai/theme', {
        'theme': text,
        'count': count,
        'language': language,
        'difficulty': difficulty,
      }),
    );
  }

  Future<void> template() => perform(context, () async {
    final data = await widget.api.download('/assistance/excel/template');
    if (mounted) {
      await exportFile(context, data, 'quizora-questions.xlsx', excelMime);
    }
  });

  Future<void> edit(int index) async {
    final revision = await showDialog<Json>(
      context: context,
      builder: (_) => ProposalEditor(question: questions[index]),
    );
    if (mounted && revision != null) {
      setState(() => questions[index] = revision);
    }
  }

  Future<void> approve() async {
    if (busy) return;
    final id = preview?['proposalId'];
    if (id == null || questions.isEmpty) return;
    setState(() => busy = true);
    await perform(context, () async {
      await widget.api.post('/assistance/proposals/$id/approve', {
        'quizId': widget.draft['id'],
        'questions': questions,
      });
      if (mounted) {
        notice(context, 'Questions ajoutées au brouillon.');
        Navigator.pop(context);
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Studio')),
    body: Board(
      title: 'Importer ou générer',
      caption: (widget.draft['content'] as Json)['title'] as String,
      children: [
        const QuizArtwork('Informatique', height: 94),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(
                'Importer des QCM',
                icon: Icons.table_view_outlined,
              ),
              const SizedBox(height: 5),
              const Text(
                'Remplissez le modèle Excel. Dans la colonne corrects, saisissez les positions des bonnes réponses, par exemple 1,3.',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: template,
                    child: const Text('Télécharger le modèle'),
                  ),
                  FilledButton.tonal(
                    onPressed: busy ? null : () => pick(pdf: false),
                    child: const Text('Choisir un fichier .xlsx'),
                  ),
                ],
              ),
            ],
          ),
        ),
        AsyncContent(
          future: capability,
          onRetry: () => setState(() {
            capability = widget.api.get('/assistance');
          }),
          builder: (settings) => [
            if (settings['aiEnabled'] == true)
              aiPanel()
            else
              const Panel(
                child: Text('La génération IA est désactivée sur ce serveur.'),
              ),
          ],
        ),
        if (busy) const LinearProgressIndicator(),
        if (preview case final Json proposal) ...review(proposal),
      ],
    ),
  );

  Widget aiPanel() => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          'Génération assistée',
          icon: Icons.auto_awesome_outlined,
        ),
        const SizedBox(height: 5),
        const Text(
          'Le thème ou un extrait du PDF sera envoyé au fournisseur IA configuré.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 110,
              child: DropdownButtonFormField<int>(
                initialValue: count,
                decoration: const InputDecoration(labelText: 'Questions'),
                items: [
                  for (var i = 1; i <= 10; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => count = value!),
              ),
            ),
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<String>(
                initialValue: difficulty,
                decoration: const InputDecoration(labelText: 'Difficulté'),
                items: ['EASY', 'MEDIUM', 'HARD'].map(option).toList(),
                onChanged: busy
                    ? null
                    : (value) => setState(() => difficulty = value!),
              ),
            ),
            SizedBox(
              width: 145,
              child: DropdownButtonFormField<String>(
                initialValue: language,
                decoration: const InputDecoration(labelText: 'Langue'),
                items: const [
                  DropdownMenuItem(value: 'fr', child: Text('Français')),
                  DropdownMenuItem(value: 'en', child: Text('Anglais')),
                  DropdownMenuItem(value: 'ar', child: Text('Arabe')),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => language = value!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: theme,
          enabled: !busy,
          maxLength: 500,
          decoration: const InputDecoration(labelText: 'Thème'),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: busy ? null : generate,
              child: const Text('Générer par thème'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => pick(pdf: true),
              child: const Text('Générer depuis un PDF'),
            ),
          ],
        ),
      ],
    ),
  );

  List<Widget> review(Json proposal) {
    final errors = objects(proposal['errors']);
    final acceptable = proposal['proposalId'] != null;
    return [
      const SizedBox(height: 14),
      Text(
        'Vérifier les questions',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 5),
      Text("Source · ${proposal['reference']}"),
      const SizedBox(height: 8),
      if (errors.isNotEmpty)
        Panel(
          color: accentSurface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Corrigez le classeur, puis importez-le à nouveau.'),
              for (final error in errors)
                Text("Ligne ${error['row']} · ${error['message']}"),
            ],
          ),
        ),
      for (final (index, question) in questions.indexed)
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question['prompt'] as String,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final (choice, value)
                  in (question['choices'] as List).indexed)
                Text(
                  "${(question['correct'] as List).contains(choice) ? '✓' : '•'} $value",
                ),
              Text("${question['points']} points"),
              if (acceptable)
                Wrap(
                  children: [
                    TextButton(
                      onPressed: busy ? null : () => edit(index),
                      child: const Text('Modifier'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() => questions.removeAt(index)),
                      child: const Text('Écarter'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      if (acceptable)
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: busy || questions.isEmpty ? null : approve,
            child: const Text('Valider et ajouter au brouillon'),
          ),
        ),
    ];
  }
}

class ProposalEditor extends StatefulWidget {
  const ProposalEditor({super.key, required this.question});
  final Json question;

  @override
  State<ProposalEditor> createState() => _ProposalEditorState();
}

class _ProposalEditorState extends State<ProposalEditor> {
  final form = GlobalKey<FormState>();
  late final prompt = TextEditingController(
    text: widget.question['prompt'] as String,
  );
  late final points = TextEditingController(
    text: widget.question['points'].toString(),
  );
  late final choices = TextEditingController(
    text: (widget.question['choices'] as List).join('\n'),
  );
  late final correct = TextEditingController(
    text: (widget.question['correct'] as List)
        .cast<int>()
        .map((i) => i + 1)
        .join(','),
  );

  @override
  void dispose() {
    for (final controller in [prompt, points, choices, correct]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> get options =>
      choices.text.trim().split('\n').map((value) => value.trim()).toList();
  List<int?> get answers => correct.text
      .split(',')
      .map((value) => int.tryParse(value.trim()))
      .toList();
  bool get mcq => widget.question['type'] == 'MCQ';

  void save() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'prompt': prompt.text.trim(),
      'type': widget.question['type'],
      'points': int.parse(points.text),
      'choices': mcq ? options : <String>[],
      'correct': mcq
          ? answers.map((value) => value! - 1).toSet().toList()
          : <int>[],
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Réviser la proposition'),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: prompt,
            maxLines: 3,
            maxLength: 1500,
            decoration: const InputDecoration(labelText: 'Énoncé'),
            validator: (value) =>
                value!.trim().isEmpty ? 'Énoncé requis' : null,
          ),
          if (mcq) ...[
            TextFormField(
              controller: choices,
              decoration: const InputDecoration(
                labelText: 'Un choix par ligne',
              ),
              maxLines: 5,
              validator: (_) =>
                  options.length < 2 ||
                      options.length > 8 ||
                      options.toSet().length != options.length ||
                      options.any(
                        (value) => value.isEmpty || value.length > 500,
                      )
                  ? 'Saisissez de 2 à 8 choix distincts et non vides.'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: correct,
              decoration: const InputDecoration(
                labelText: 'Positions correctes (ex. 1,3)',
              ),
              validator: (_) =>
                  answers.any(
                    (value) =>
                        value == null || value < 1 || value > options.length,
                  )
                  ? 'Indiquez les positions des bons choix.'
                  : null,
            ),
            const SizedBox(height: 10),
          ],
          TextFormField(
            controller: points,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Points'),
            validator: (value) {
              final number = int.tryParse(value ?? '');
              return number == null || number < 1 || number > 100
                  ? 'Entre 1 et 100'
                  : null;
            },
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
        onPressed: save,
        child: const Text('Enregistrer la révision'),
      ),
    ],
  );
}
