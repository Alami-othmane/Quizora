import 'package:flutter/material.dart';

import '../../../core/constants/enums.dart';
import '../../quizzes/models/quiz_models.dart';

class ProposalEditorDialog extends StatefulWidget {
  const ProposalEditorDialog({super.key, required this.question});

  final QuestionModel question;

  @override
  State<ProposalEditorDialog> createState() => _ProposalEditorDialogState();
}

class _ProposalEditorDialogState extends State<ProposalEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _prompt = TextEditingController(text: widget.question.prompt);
  late final _points = TextEditingController(
    text: widget.question.points.toString(),
  );
  late final _choices = TextEditingController(
    text: widget.question.choices.join('\n'),
  );
  late final _correct = TextEditingController(
    text: widget.question.correct.map((i) => i + 1).join(','),
  );

  @override
  void dispose() {
    for (final controller in [_prompt, _points, _choices, _correct]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> get _options =>
      _choices.text.trim().split('\n').map((value) => value.trim()).toList();

  List<int?> get _answers => _correct.text
      .split(',')
      .map((value) => int.tryParse(value.trim()))
      .toList();

  bool get _isMcq => widget.question.type == QuestionType.mcq;

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      QuestionModel(
        prompt: _prompt.text.trim(),
        type: widget.question.type,
        points: int.parse(_points.text),
        choices: _isMcq ? _options : const [],
        correct: _isMcq
            ? _answers.map((value) => value! - 1).toSet().toList()
            : const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Réviser la proposition'),
    scrollable: true,
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _prompt,
            maxLines: 3,
            maxLength: 1500,
            decoration: const InputDecoration(labelText: 'Énoncé'),
            validator: (value) =>
                value!.trim().isEmpty ? 'Énoncé requis' : null,
          ),
          if (_isMcq) ...[
            TextFormField(
              controller: _choices,
              decoration: const InputDecoration(
                labelText: 'Un choix par ligne',
              ),
              maxLines: 5,
              validator: (_) =>
                  _options.length < 2 ||
                      _options.length > 8 ||
                      _options.toSet().length != _options.length ||
                      _options.any(
                        (value) => value.isEmpty || value.length > 500,
                      )
                  ? 'Saisissez de 2 à 8 choix distincts et non vides.'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _correct,
              decoration: const InputDecoration(
                labelText: 'Positions correctes (ex. 1,3)',
              ),
              validator: (_) =>
                  _answers.any(
                    (value) =>
                        value == null || value < 1 || value > _options.length,
                  )
                  ? 'Indiquez les positions des bons choix.'
                  : null,
            ),
            const SizedBox(height: 10),
          ],
          TextFormField(
            controller: _points,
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
        onPressed: _save,
        child: const Text('Enregistrer la révision'),
      ),
    ],
  );
}
