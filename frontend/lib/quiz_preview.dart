import 'package:flutter/material.dart';

import 'api.dart';
import 'components.dart';
import 'theme.dart';

class QuizPreview extends StatefulWidget {
  const QuizPreview({
    super.key,
    required this.title,
    required this.subject,
    required this.questions,
    this.inline = false,
  });

  final String title;
  final String subject;
  final List<Json> questions;
  final bool inline;

  @override
  State<QuizPreview> createState() => _QuizPreviewState();
}

class _QuizPreviewState extends State<QuizPreview> {
  int current = 0;
  final choices = <int>{};

  void move(int step) => setState(() {
    current += step;
    choices.clear();
  });

  @override
  void didUpdateWidget(covariant QuizPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (current >= widget.questions.length) {
      current = 0;
      choices.clear();
    } else if (current < oldWidget.questions.length) {
      final oldQuestion = oldWidget.questions[current];
      final question = widget.questions[current];
      if (oldQuestion['prompt'] != question['prompt'] ||
          oldQuestion['type'] != question['type']) {
        choices.clear();
      }
      choices.removeWhere(
        (index) => index >= (question['choices'] as List).length,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title.isEmpty ? 'Aperçu du quiz' : widget.title;
    final content = previewContent(context);
    final actions = [
      if (current > 0)
        TextButton(onPressed: () => move(-1), child: const Text('Précédente')),
      if (current + 1 < widget.questions.length)
        TextButton(onPressed: () => move(1), child: const Text('Suivante')),
    ];
    if (widget.inline) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading(
            'Aperçu du quiz',
            icon: Icons.visibility_outlined,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: navy,
              border: Border.all(
                color: lavender.withValues(alpha: .7),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Tag('Quizora', icon: Icons.bolt_rounded)),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  content,
                  if (actions.isNotEmpty)
                    Wrap(alignment: WrapAlignment.end, children: actions),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: SizedBox(width: 500, child: content),
      actions: [
        ...actions,
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }

  Widget previewContent(BuildContext context) {
    final question = widget.questions.isEmpty
        ? null
        : widget.questions[current];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.subject.isNotEmpty) ...[
          QuizArtwork(
            widget.subject,
            title: widget.title,
            height: widget.inline ? 96 : 74,
          ),
          const SizedBox(height: 10),
        ],
        if (!widget.inline) ...[
          const Text(
            'Aperçu participant. Les réponses ne sont pas enregistrées.',
          ),
          const SizedBox(height: 12),
        ],
        if (question == null)
          const Text('Ajoutez une question pour afficher son aperçu.')
        else ...[
          Tag('Question ${current + 1} / ${widget.questions.length}'),
          const SizedBox(height: 10),
          Text(
            (question['prompt'] as String).isEmpty
                ? 'Énoncé à compléter'
                : question['prompt'] as String,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: ink),
          ),
          const SizedBox(height: 12),
          if (question['type'] == 'OPEN')
            TextField(
              key: ValueKey(current),
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Votre réponse'),
            )
          else
            for (final (index, option) in (question['choices'] as List).indexed)
              AnswerOption(
                index: index,
                text: (option as String).isEmpty ? 'Choix à compléter' : option,
                selected: choices.contains(index),
                onTap: () => setState(
                  () => choices.contains(index)
                      ? choices.remove(index)
                      : choices.add(index),
                ),
              ),
        ],
      ],
    );
  }
}
