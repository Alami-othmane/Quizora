import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../models/quiz_models.dart';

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
  final List<QuestionModel> questions;
  final bool inline;

  @override
  State<QuizPreview> createState() => _QuizPreviewState();
}

class _QuizPreviewState extends State<QuizPreview> {
  int _current = 0;
  final _choices = <int>{};

  void _move(int step) => setState(() {
    _current += step;
    _choices.clear();
  });

  @override
  void didUpdateWidget(covariant QuizPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_current >= widget.questions.length) {
      _current = 0;
      _choices.clear();
    } else if (_current < oldWidget.questions.length) {
      final oldQuestion = oldWidget.questions[_current];
      final question = widget.questions[_current];
      if (oldQuestion.prompt != question.prompt ||
          oldQuestion.type != question.type) {
        _choices.clear();
      }
      _choices.removeWhere((index) => index >= question.choices.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title.isEmpty ? 'Aperçu du quiz' : widget.title;
    final content = _previewContent(context);
    final actions = [
      if (_current > 0)
        TextButton(onPressed: () => _move(-1), child: const Text('Précédente')),
      if (_current + 1 < widget.questions.length)
        TextButton(onPressed: () => _move(1), child: const Text('Suivante')),
    ];
    if (widget.inline) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeading('Aperçu du quiz', icon: LucideIcons.eye),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.canvas,
              border: Border.all(color: AppColors.borderStrong, width: 1.5),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandMark()),
                  const SizedBox(height: 10),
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

  Widget _previewContent(BuildContext context) {
    final question = widget.questions.isEmpty
        ? null
        : widget.questions[_current];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.subject.isNotEmpty) ...[
          QuizArtwork(
            widget.subject,
            title: widget.title,
            height: widget.inline ? 90 : 76,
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
          Align(
            alignment: Alignment.centerLeft,
            child: Tag('Question ${_current + 1} / ${widget.questions.length}'),
          ),
          const SizedBox(height: 10),
          Text(
            question.prompt.isEmpty ? 'Énoncé à compléter' : question.prompt,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: AppColors.navy),
          ),
          const SizedBox(height: 12),
          if (question.type == QuestionType.open)
            TextField(
              key: ValueKey(_current),
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Votre réponse'),
            )
          else
            for (final (index, option) in question.choices.indexed)
              AnswerOption(
                index: index,
                text: option.isEmpty ? 'Choix à compléter' : option,
                selected: _choices.contains(index),
                onTap: () => setState(
                  () => _choices.contains(index)
                      ? _choices.remove(index)
                      : _choices.add(index),
                ),
              ),
        ],
      ],
    );
  }
}
