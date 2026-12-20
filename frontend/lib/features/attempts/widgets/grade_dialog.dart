import 'package:flutter/material.dart';

class GradeDialog extends StatefulWidget {
  const GradeDialog({super.key, required this.maximum});

  final int maximum;

  @override
  State<GradeDialog> createState() => _GradeDialogState();
}

class _GradeDialogState extends State<GradeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _grade = TextEditingController();
  final _feedback = TextEditingController();

  @override
  void dispose() {
    _grade.dispose();
    _feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Noter la réponse'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _grade,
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
            controller: _feedback,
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
          if (_formKey.currentState!.validate()) {
            Navigator.pop(context, (int.parse(_grade.text), _feedback.text));
          }
        },
        child: const Text('Valider'),
      ),
    ],
  );
}
