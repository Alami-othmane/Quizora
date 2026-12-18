import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_layout.dart';
import '../../assistance/repositories/assistance_repository.dart';

class AiQuizGeneratorScreen extends StatefulWidget {
  const AiQuizGeneratorScreen({super.key});

  @override
  State<AiQuizGeneratorScreen> createState() => _AiQuizGeneratorScreenState();
}

class _AiQuizGeneratorScreenState extends State<AiQuizGeneratorScreen> {
  static const _countPresets = [3, 5, 8, 10, 15];
  static const _minCount = 1;
  static const _maxCount = 15;
  static const _languages = [
    ('fr', 'Français'),
    ('en', 'Anglais'),
    ('es', 'Espagnol'),
    ('ar', 'Arabe'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _topicController = TextEditingController();

  int _questionCount = 5;
  AiQuestionTypeMode _questionType = AiQuestionTypeMode.mcq;
  QuizDifficulty _difficulty = QuizDifficulty.medium;
  String _language = 'fr';
  bool _isGenerating = false;
  String? _error;

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_isGenerating) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isGenerating = true;
      _error = null;
    });
    try {
      final generated = await context.read<AssistanceRepository>().generateQuiz(
        topic: _topicController.text.trim(),
        count: _questionCount,
        questionType: _questionType,
        difficulty: _difficulty,
        language: _language,
      );
      if (!mounted) return;
      context.pushReplacementNamed(AppRoutes.editor, extra: generated);
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _error = failure.toString();
        _isGenerating = false;
      });
    }
  }

  void _switchToManual() {
    context.pushReplacementNamed(AppRoutes.editor);
  }

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Nouveau quiz IA'),
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      body: Column(
        children: [
          if (_isGenerating) const LinearProgressIndicator(minHeight: 2.5),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.tealSoft,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            border: Border.all(color: AppColors.tealBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  LucideIcons.sparkles,
                                  size: 19,
                                  color: AppColors.tealDark,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Décrivez votre sujet et l’IA prépare un quiz complet que vous pourrez relire et modifier avant publication.',
                                  style: typography.bodySmall?.copyWith(
                                    color: AppColors.navy,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_error != null) ...[
                          Panel(
                            color: AppColors.dangerSoft,
                            borderColor: AppColors.danger.withValues(
                              alpha: 0.35,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      LucideIcons.circleAlert,
                                      size: 18,
                                      color: AppColors.danger,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: typography.bodyMedium?.copyWith(
                                          color: AppColors.danger,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: _isGenerating
                                        ? null
                                        : _switchToManual,
                                    icon: const Icon(
                                      LucideIcons.pencil,
                                      size: 15,
                                    ),
                                    label: const Text('Créer manuellement'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sujet du quiz',
                                style: typography.titleMedium?.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Précisez le thème, le niveau scolaire ou les notions clés à couvrir.',
                                style: typography.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                key: const ValueKey('Sujet IA'),
                                controller: _topicController,
                                enabled: !_isGenerating,
                                minLines: 3,
                                maxLines: 5,
                                maxLength: 500,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Décrivez le thème',
                                  hintText: 'Ex : La photosynthèse au lycée, réactions lumineuses et cycle de Calvin…',
                                  alignLabelWithHint: true,
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) {
                                    return 'Décrivez le sujet du quiz.';
                                  }
                                  if (text.length < 3) {
                                    return 'Ajoutez quelques mots pour guider la génération.';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Nombre de questions',
                                          style: typography.titleMedium
                                              ?.copyWith(
                                                color: AppColors.navy,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        Text(
                                          'Entre $_minCount et $_maxCount questions',
                                          style: typography.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.canvas,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Moins de questions',
                                          visualDensity: VisualDensity.compact,
                                          onPressed:
                                              _isGenerating ||
                                                  _questionCount <= _minCount
                                              ? null
                                              : () => setState(
                                                  () => _questionCount--,
                                                ),
                                          icon: const Icon(
                                            LucideIcons.minus,
                                            size: 16,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 30,
                                          child: Text(
                                            '$_questionCount',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: AppColors.navy,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Plus de questions',
                                          visualDensity: VisualDensity.compact,
                                          onPressed:
                                              _isGenerating ||
                                                  _questionCount >= _maxCount
                                              ? null
                                              : () => setState(
                                                  () => _questionCount++,
                                                ),
                                          icon: const Icon(
                                            LucideIcons.plus,
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final preset in _countPresets)
                                    ChoiceChip(
                                      label: Text('$preset'),
                                      selected: _questionCount == preset,
                                      showCheckmark: false,
                                      onSelected: _isGenerating
                                          ? null
                                          : (_) => setState(
                                              () => _questionCount = preset,
                                            ),
                                      backgroundColor: AppColors.canvas,
                                      selectedColor: AppColors.tealSoft,
                                      side: BorderSide(
                                        color: _questionCount == preset
                                            ? AppColors.tealBorder
                                            : AppColors.border,
                                      ),
                                      labelStyle: TextStyle(
                                        color: _questionCount == preset
                                            ? AppColors.tealDark
                                            : AppColors.slate,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Type de questions',
                                style: typography.titleMedium?.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              for (final (index, mode)
                                  in AiQuestionTypeMode.values.indexed) ...[
                                if (index > 0) const SizedBox(height: 8),
                                _QuestionTypeCard(
                                  mode: mode,
                                  selected: _questionType == mode,
                                  enabled: !_isGenerating,
                                  onTap: () =>
                                      setState(() => _questionType = mode),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Difficulté',
                                style: typography.titleMedium?.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final diff in QuizDifficulty.values)
                                    ChoiceChip(
                                      label: Text(diff.label),
                                      selected: _difficulty == diff,
                                      showCheckmark: false,
                                      onSelected: _isGenerating
                                          ? null
                                          : (_) => setState(
                                              () => _difficulty = diff,
                                            ),
                                      backgroundColor: AppColors.canvas,
                                      selectedColor: AppColors.tealSoft,
                                      side: BorderSide(
                                        color: _difficulty == diff
                                            ? AppColors.tealBorder
                                            : AppColors.border,
                                      ),
                                      labelStyle: TextStyle(
                                        color: _difficulty == diff
                                            ? AppColors.tealDark
                                            : AppColors.slate,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Langue',
                                style: typography.titleMedium?.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final (code, label) in _languages)
                                    ChoiceChip(
                                      label: Text(label),
                                      selected: _language == code,
                                      showCheckmark: false,
                                      onSelected: _isGenerating
                                          ? null
                                          : (_) => setState(
                                              () => _language = code,
                                            ),
                                      backgroundColor: AppColors.canvas,
                                      selectedColor: AppColors.tealSoft,
                                      side: BorderSide(
                                        color: _language == code
                                            ? AppColors.tealBorder
                                            : AppColors.border,
                                      ),
                                      labelStyle: TextStyle(
                                        color: _language == code
                                            ? AppColors.tealDark
                                            : AppColors.slate,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: AppColors.surface,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton(
                          onPressed: _isGenerating ? null : _generate,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isGenerating
                              ? const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.slateMuted,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Text('Génération en cours…'),
                                  ],
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(LucideIcons.sparkles, size: 18),
                                    SizedBox(width: 8),
                                    Text('Générer le quiz'),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionTypeCard extends StatelessWidget {
  const _QuestionTypeCard({
    required this.mode,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AiQuestionTypeMode mode;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (mode) {
      AiQuestionTypeMode.mcq => LucideIcons.listChecks,
      AiQuestionTypeMode.open => LucideIcons.alignLeft,
      AiQuestionTypeMode.mixed => LucideIcons.layers,
    };

    return Material(
      color: selected ? AppColors.tealSoft : AppColors.canvas,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: selected ? AppColors.teal : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected ? AppColors.surface : AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: selected ? AppColors.tealDark : AppColors.slate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mode.description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? LucideIcons.circleCheck : LucideIcons.circle,
                size: 19,
                color: selected ? AppColors.teal : AppColors.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
