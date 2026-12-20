import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_exporter.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../attempts/providers/activity_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../groups/providers/groups_provider.dart';
import '../../live/providers/live_provider.dart';
import '../models/quiz_models.dart';
import '../providers/library_provider.dart';
import '../providers/studio_provider.dart';
import '../widgets/quiz_preview.dart';

class EditableQuestion {
  EditableQuestion([QuestionModel? data])
    : prompt = TextEditingController(text: data?.prompt ?? ''),
      points = TextEditingController(text: (data?.points ?? 1).toString()),
      type = data?.type ?? QuestionType.mcq,
      choices = [
        for (final choice
            in (data != null && data.choices.isNotEmpty)
                ? data.choices
                : const ['', ''])
          TextEditingController(text: choice),
      ],
      correct = (data?.correct ?? const <int>[]).toSet();

  final TextEditingController prompt;
  final TextEditingController points;
  QuestionType type;
  final List<TextEditingController> choices;
  Set<int> correct;

  void removeChoice(int index) {
    choices.removeAt(index).dispose();
    correct = {
      for (final value in correct)
        if (value != index) value > index ? value - 1 : value,
    };
  }

  QuestionModel toModel() => QuestionModel(
    prompt: prompt.text.trim(),
    type: type,
    points: int.tryParse(points.text) ?? 0,
    choices: type == QuestionType.mcq
        ? choices.map((choice) => choice.text.trim()).toList()
        : const [],
    correct: type == QuestionType.mcq ? correct.toList() : const [],
  );

  void dispose() {
    prompt.dispose();
    points.dispose();
    for (final choice in choices) {
      choice.dispose();
    }
  }
}

class QuizEditorScreen extends StatefulWidget {
  const QuizEditorScreen({super.key, this.draft, this.initialContent});

  final QuizDraft? draft;
  final QuizContent? initialContent;

  @override
  State<QuizEditorScreen> createState() => _QuizEditorScreenState();
}

class _QuizEditorScreenState extends State<QuizEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final QuizContent _initial =
      widget.draft?.content ?? widget.initialContent ?? const QuizContent();
  late final _title = TextEditingController(text: _initial.title);
  late final _subject = TextEditingController(text: _initial.subject);
  late final _description = TextEditingController(text: _initial.description);
  late final _duration = TextEditingController(
    text: _initial.durationSeconds.toString(),
  );
  late final _attempts = TextEditingController(
    text: _initial.maxAttempts.toString(),
  );
  late QuizDifficulty _difficulty = _initial.difficulty;
  late QuizVisibility _visibility = _initial.visibility;
  late final List<EditableQuestion> _questions = [
    for (final data in _initial.questions) EditableQuestion(data),
  ];
  final _collapsed = <EditableQuestion>{};
  String? _draftId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _draftId = widget.draft?.id;
    _collapsed.addAll(_questions.skip(1));
  }

  @override
  void dispose() {
    for (final field in [
      _title,
      _subject,
      _description,
      _duration,
      _attempts,
    ]) {
      field.dispose();
    }
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  Future<void> _save({required bool publish}) async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) {
      setState(_collapsed.clear);
      return;
    }
    setState(() => _busy = true);
    await runAction(context, () async {
      final content = QuizContent(
        title: _title.text.trim(),
        subject: _subject.text.trim(),
        description: _description.text.trim(),
        difficulty: _difficulty,
        visibility: _visibility,
        durationSeconds: int.tryParse(_duration.text) ?? 0,
        maxAttempts: int.tryParse(_attempts.text) ?? 0,
        questions: _questions.map((question) => question.toModel()).toList(),
      );
      final saved = await context.read<StudioProvider>().saveDraft(
        draftId: _draftId,
        content: content,
        publish: publish,
      );
      _draftId = saved.id;
      if (mounted) {
        try {
          context.read<LibraryProvider>().invalidate();
        } on ProviderNotFoundException {
          // Optional provider in isolated tests.
        }
        try {
          context.read<DashboardProvider>().invalidate();
        } on ProviderNotFoundException {
          // Optional provider in isolated tests.
        }
        Navigator.pop(context);
      }
    });
    if (mounted) setState(() => _busy = false);
  }

  void _invalidateRelatedData() {
    try {
      context.read<LibraryProvider>().invalidate();
    } on ProviderNotFoundException {
      // Optional provider in isolated tests.
    }
    try {
      context.read<DashboardProvider>().invalidate();
    } on ProviderNotFoundException {
      // Optional provider in isolated tests.
    }
    try {
      context.read<LiveRoomsProvider>().invalidate();
    } on ProviderNotFoundException {
      // Optional provider in isolated tests.
    }
    try {
      context.read<ActivityProvider>().invalidate();
    } on ProviderNotFoundException {
      // Optional provider in isolated tests.
    }
    try {
      context.read<GroupsProvider>().invalidate();
    } on ProviderNotFoundException {
      // Optional provider in isolated tests.
    }
  }

  Future<void> _delete() async {
    final id = _draftId;
    if (_busy || id == null) return;
    final title = _title.text.trim().isEmpty ? 'Ce quiz' : _title.text.trim();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Supprimer le quiz ?',
      message:
          '« $title » ainsi que ses versions publiées, tentatives, devoirs et salons en direct associés seront définitivement supprimés.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (!mounted || !confirmed) return;
    setState(() => _busy = true);
    final ok = await runAction(context, () async {
      await context.read<StudioProvider>().deleteQuiz(id);
      if (mounted) _invalidateRelatedData();
    });
    if (!mounted) return;
    if (ok) {
      showNotice(context, 'Quiz supprimé.');
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  Future<void> _preview() => showDialog<void>(
    context: context,
    builder: (_) => QuizPreview(
      title: _title.text.trim(),
      subject: _subject.text.trim(),
      questions: _questions.map((question) => question.toModel()).toList(),
    ),
  );

  Widget _buildBottomBar(BuildContext context) {
    final secondaryShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final primaryShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    final previewButton = OutlinedButton.icon(
      onPressed: _busy ? null : _preview,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: secondaryShape,
      ),
      icon: const Icon(LucideIcons.eye, size: 17),
      label: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Aperçu', maxLines: 1),
      ),
    );

    final saveButton = OutlinedButton.icon(
      onPressed: _busy ? null : () => _save(publish: false),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: secondaryShape,
      ),
      icon: const Icon(LucideIcons.save, size: 17),
      label: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Enregistrer', maxLines: 1),
      ),
    );

    final publishButton = FilledButton.icon(
      onPressed: _busy ? null : () => _save(publish: true),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: primaryShape,
      ),
      icon: const Icon(LucideIcons.upload, size: 17),
      label: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Enregistrer et publier', maxLines: 1),
      ),
    );

    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 640;
              return Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: compact
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 48,
                                      child: previewButton,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: SizedBox(
                                      height: 48,
                                      child: saveButton,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SizedBox(height: 50, child: publishButton),
                            ],
                          )
                        : Row(
                            children: [
                              SizedBox(height: 48, child: previewButton),
                              const Spacer(),
                              SizedBox(height: 48, child: saveButton),
                              const SizedBox(width: 10),
                              SizedBox(height: 48, child: publishButton),
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Studio / Éditeur'),
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      actions: [
        if (_draftId != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Tooltip(
                message: 'Supprimer le quiz',
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: OutlinedButton(
                    onPressed: _busy ? null : _delete,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.dangerSoft,
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.25),
                      ),
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(42, 42),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Icon(LucideIcons.trash2, size: 17),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
    bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : _buildBottomBar(context),
    body: Form(
      key: _formKey,
      child: Board(
        title: widget.draft == null ? 'Créer un quiz' : 'Modifier le quiz',
        maxWidth: 1320,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(),
            ),
          if (widget.initialContent != null && _draftId == null)
            const Panel(
              color: AppColors.tealSoft,
              borderColor: AppColors.tealBorder,
              child: Row(
                children: [
                  Icon(
                    LucideIcons.sparkles,
                    size: 18,
                    color: AppColors.tealDark,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Quiz généré par l’IA — relisez et ajustez les questions avant d’enregistrer ou de publier.',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1150;
              final split = constraints.maxWidth >= 720;
              final details = _quizDetails();
              final settings = _quizSettings();
              final questionList = _questionListPanel();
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
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: settings),
                  if (wide) ...[
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 4,
                      child: Panel(
                        child: QuizPreview(
                          inline: true,
                          title: _title.text.trim(),
                          subject: _subject.text.trim(),
                          questions: _questions
                              .map((item) => item.toModel())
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

  Widget _quizDetails() => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Informations générales', icon: LucideIcons.info),
        _textField(_title, 'Titre', 120),
        _textField(_subject, 'Sujet', 80),
        DropdownButtonFormField<QuizDifficulty>(
          initialValue: _difficulty,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Difficulté'),
          items: [
            for (final item in QuizDifficulty.values)
              DropdownMenuItem(value: item, child: Text(item.label)),
          ],
          onChanged: _busy
              ? null
              : (value) => setState(() => _difficulty = value!),
        ),
        const SizedBox(height: 12),
        _textField(
          _description,
          'Description',
          2000,
          required: false,
          lines: 2,
        ),
      ],
    ),
  );

  Widget _quizSettings() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(
              'Configuration du quiz',
              icon: LucideIcons.sliders,
            ),
            _numberField(_duration, 'Durée du quiz (secondes)', 10, 7200),
            const SizedBox(height: 12),
            _numberField(_attempts, 'Nombre de tentatives', 1, 50),
          ],
        ),
      ),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(
              'Publication et partage',
              icon: LucideIcons.link,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in [
                  QuizVisibility.private,
                  QuizVisibility.public,
                ])
                  ChoiceChip(
                    label: Text(value.label),
                    avatar: Icon(
                      value == QuizVisibility.private
                          ? LucideIcons.lock
                          : LucideIcons.globe,
                      size: 15,
                    ),
                    selected: _visibility == value,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _visibility = value),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _visibility == QuizVisibility.public
                  ? 'Le quiz publié apparaît dans la bibliothèque.'
                  : 'Le quiz publié s’ouvre via un lien ou un code de partage.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (widget.draft?.published == true &&
                widget.draft?.shareCode != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                'Code ${widget.draft!.shareCode}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => showQuizShareDialog(
                  context,
                  context.read<ApiClient>(),
                  widget.draft!.shareCode!,
                ),
                icon: const Icon(LucideIcons.share, size: 17),
                label: const Text('Partager la version publiée'),
              ),
            ],
          ],
        ),
      ),
    ],
  );

  Widget _questionListPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(
        'Questions (${_questions.length})',
        icon: LucideIcons.circleHelp,
        action: FilledButton.tonalIcon(
          onPressed: _busy || _questions.length >= 100
              ? null
              : () => setState(() => _questions.add(EditableQuestion())),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.tealSoft,
            foregroundColor: AppColors.tealDark,
          ),
          icon: const Icon(LucideIcons.plus, size: 17),
          label: const Text('Ajouter une question'),
        ),
      ),
      if (_questions.isEmpty)
        const EmptyState(
          'Ajoutez une question pour publier le quiz.',
          icon: LucideIcons.plus,
        ),
      for (final (index, question) in _questions.indexed)
        _questionCard(index, question),
    ],
  );

  Widget _questionCard(int index, EditableQuestion question) {
    final folded = _collapsed.contains(question);
    return Panel(
      key: ObjectKey(question),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Tag('Question ${index + 1}', icon: LucideIcons.circleHelp),
              const SizedBox(width: 6),
              Tag(
                question.type.badgeLabel,
                color: AppColors.slate,
                backgroundColor: AppColors.surfaceSubtle,
              ),
              IconButton(
                tooltip: folded ? 'Déplier la question' : 'Replier la question',
                onPressed: () => setState(
                  () => folded
                      ? _collapsed.remove(question)
                      : _collapsed.add(question),
                ),
                icon: Icon(
                  folded ? LucideIcons.chevronDown : LucideIcons.chevronUp,
                  size: 18,
                ),
              ),
              IconButton(
                tooltip: 'Monter',
                onPressed: _busy || index == 0 ? null : () => _move(index, -1),
                icon: const Icon(LucideIcons.arrowUp, size: 18),
              ),
              IconButton(
                tooltip: 'Descendre',
                onPressed: _busy || index == _questions.length - 1
                    ? null
                    : () => _move(index, 1),
                icon: const Icon(LucideIcons.arrowDown, size: 18),
              ),
              IconButton(
                tooltip: 'Supprimer la question',
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _collapsed.remove(question);
                        _questions.removeAt(index).dispose();
                      }),
                icon: const Icon(LucideIcons.trash, size: 18),
              ),
            ],
          ),
          if (folded)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                question.prompt.text.isEmpty
                    ? 'Énoncé à compléter'
                    : question.prompt.text,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ExcludeFocus(
            excluding: folded,
            child: Offstage(
              offstage: folded,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _textField(question.prompt, 'Énoncé', 1500, lines: 2),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 210,
                          child: DropdownButtonFormField<QuestionType>(
                            initialValue: question.type,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Type',
                            ),
                            items: [
                              for (final item in QuestionType.values)
                                DropdownMenuItem(
                                  value: item,
                                  child: Text(item.label),
                                ),
                            ],
                            onChanged: _busy
                                ? null
                                : (value) => setState(() {
                                    question.type = value!;
                                    if (value == QuestionType.mcq &&
                                        question.choices.isEmpty) {
                                      question.choices.addAll([
                                        TextEditingController(),
                                        TextEditingController(),
                                      ]);
                                    }
                                  }),
                          ),
                        ),
                        SizedBox(
                          width: 115,
                          child: _numberField(
                            question.points,
                            'Points',
                            1,
                            100,
                          ),
                        ),
                      ],
                    ),
                    if (question.type == QuestionType.mcq) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 6),
                        child: Text(
                          'Cochez chaque bonne réponse.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      for (final (i, control) in question.choices.indexed)
                        Row(
                          key: ObjectKey(control),
                          children: [
                            Checkbox(
                              value: question.correct.contains(i),
                              semanticLabel: 'Choix ${i + 1} correct',
                              onChanged: _busy
                                  ? null
                                  : (checked) => setState(() {
                                      checked!
                                          ? question.correct.add(i)
                                          : question.correct.remove(i);
                                    }),
                            ),
                            Expanded(
                              child: _textField(control, 'Choix ${i + 1}', 500),
                            ),
                            IconButton(
                              tooltip: 'Retirer le choix',
                              onPressed: _busy || question.choices.length <= 2
                                  ? null
                                  : () => setState(
                                      () => question.removeChoice(i),
                                    ),
                              icon: const Icon(LucideIcons.x, size: 18),
                            ),
                          ],
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _busy || question.choices.length >= 8
                              ? null
                              : () => setState(
                                  () => question.choices.add(
                                    TextEditingController(),
                                  ),
                                ),
                          icon: const Icon(LucideIcons.plus, size: 17),
                          label: const Text('Ajouter un choix'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _move(int index, int step) => setState(() {
    final question = _questions.removeAt(index);
    _questions.insert(index + step, question);
  });

  Widget _textField(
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
      enabled: !_busy,
      maxLines: lines,
      maxLength: max,
      decoration: InputDecoration(labelText: title, counterText: ''),
      validator: (value) =>
          required && value!.trim().isEmpty ? 'Champ requis' : null,
    ),
  );

  Widget _numberField(
    TextEditingController controller,
    String title,
    int min,
    int max,
  ) => TextFormField(
    controller: controller,
    enabled: !_busy,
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
