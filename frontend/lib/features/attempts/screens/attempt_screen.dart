import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../quizzes/models/quiz_models.dart';
import '../models/attempt_models.dart';
import '../providers/attempt_session_provider.dart';
import '../repositories/attempt_repository.dart';
import '../widgets/grade_dialog.dart';

class AttemptScreen extends StatelessWidget {
  const AttemptScreen({super.key, required this.initial, this.review = false});

  final AttemptView initial;
  final bool review;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AttemptSessionProvider(
        repository: context.read<AttemptRepository>(),
        initial: initial,
        review: review,
      ),
      child: const _AttemptViewBody(),
    );
  }
}

class _AttemptViewBody extends StatefulWidget {
  const _AttemptViewBody();

  @override
  State<_AttemptViewBody> createState() => _AttemptViewBodyState();
}

class _AttemptViewBodyState extends State<_AttemptViewBody> {
  final _openText = TextEditingController();
  int _syncedQuestionIndex = -1;

  @override
  void dispose() {
    _openText.dispose();
    super.dispose();
  }

  void _syncController(AttemptSessionProvider session) {
    if (_syncedQuestionIndex != session.currentIndex) {
      _syncedQuestionIndex = session.currentIndex;
      _openText.text = session.currentOpenText;
    }
  }

  Future<void> _grade(
    AttemptSessionProvider session,
    QuestionModel question,
  ) async {
    final input = await showDialog<(int, String)>(
      context: context,
      builder: (_) => GradeDialog(maximum: question.points),
    );
    if (!mounted || input == null) return;
    final ok = await session.gradeQuestion(
      question.index ?? 0,
      points: input.$1,
      feedback: input.$2,
    );
    if (mounted && !ok && session.lastError != null) {
      showNotice(context, session.lastError!);
    }
  }

  Future<void> _jumpTo(AttemptSessionProvider session, int target) async {
    final ok = await session.jumpTo(target);
    if (!mounted) return;
    if (!ok && session.lastError != null) {
      showNotice(context, session.lastError!);
    } else if (ok) {
      _syncedQuestionIndex = -1;
    }
  }

  Future<void> _saveAndContinue(AttemptSessionProvider session) async {
    final ok = await session.saveAndContinue();
    if (!mounted) return;
    if (!ok && session.lastError != null) {
      showNotice(context, session.lastError!);
    } else {
      _syncedQuestionIndex = -1;
    }
  }

  Future<void> _submit(AttemptSessionProvider session) async {
    final ok = await session.submit();
    if (mounted && !ok && session.lastError != null) {
      showNotice(context, session.lastError!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AttemptSessionProvider>(
      builder: (context, session, _) {
        _syncController(session);
        if (session.isActive) {
          return _buildActiveScaffold(context, session);
        }
        return _buildResultsScaffold(context, session);
      },
    );
  }

  Widget _buildActiveScaffold(
    BuildContext context,
    AttemptSessionProvider session,
  ) {
    final questions = session.questions;
    final index = session.currentIndex;
    final question = session.currentQuestion;
    final isOpen = question.type == QuestionType.open;
    final isLast = index + 1 == questions.length;
    final fraction = session.remainingMs / session.totalDurationMs;
    final lowTime = fraction < 0.2;
    final answered = session.isQuestionAnswered(index);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        toolbarHeight: 60,
        backgroundColor: AppColors.surface,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        leading: IconButton(
          tooltip: 'Quitter',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(LucideIcons.x, size: 20),
        ),
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    session.result.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${index + 1}/${questions.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tealDark,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (index + 1) / questions.length,
                minHeight: 6,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 8),
            child: Semantics(
              label:
                  'Temps restant ${formatMinuteSecond(session.remainingSeconds)}',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: lowTime ? AppColors.warningSoft : AppColors.tealSoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: lowTime
                        ? AppColors.warning.withValues(alpha: 0.35)
                        : AppColors.tealBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.clock,
                      size: 14,
                      color: lowTime ? AppColors.warning : AppColors.tealDark,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      formatMinuteSecond(session.remainingSeconds),
                      style: TextStyle(
                        color: lowTime ? AppColors.warning : AppColors.tealDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (session.isBusy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (questions.length > 1) ...[
                        _QuestionStepper(
                          count: questions.length,
                          currentIndex: index,
                          isAnswered: session.isQuestionAnswered,
                          canJump: !session.isBusy,
                          onSelect: (target) => _jumpTo(session, target),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Panel(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Tag(
                                  question.type.attemptLabel,
                                  icon: LucideIcons.circleHelp,
                                ),
                                Tag(
                                  '${question.points} pt${question.points > 1 ? 's' : ''}',
                                  color: AppColors.slate,
                                  backgroundColor: AppColors.surfaceSubtle,
                                ),
                                if (answered && !session.isDirty)
                                  const Tag(
                                    'Enregistrée',
                                    icon: LucideIcons.circleCheck,
                                    color: AppColors.success,
                                    backgroundColor: AppColors.successSoft,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              question.prompt,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(height: 1.32),
                            ),
                            const SizedBox(height: 20),
                            if (isOpen)
                              TextField(
                                controller: _openText,
                                enabled:
                                    !session.isBusy && session.remainingMs > 0,
                                maxLines: 6,
                                minLines: 4,
                                maxLength: 4000,
                                decoration: InputDecoration(
                                  labelText: 'Votre réponse',
                                  hintText: 'Rédigez votre réponse ici…',
                                  alignLabelWithHint: true,
                                  filled: true,
                                  fillColor: AppColors.canvas,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                ),
                                onChanged: session.updateOpenText,
                              )
                            else
                              for (final (i, choice)
                                  in question.choices.indexed)
                                AnswerOption(
                                  index: i,
                                  selected: session.selectedChoices.contains(i),
                                  text: choice,
                                  prominent: true,
                                  onTap:
                                      session.isBusy || session.remainingMs == 0
                                      ? null
                                      : () => session.toggleChoice(i),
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
          _buildBottomActionBar(context, session, isLast: isLast),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(
    BuildContext context,
    AttemptSessionProvider session, {
    required bool isLast,
  }) {
    final index = session.currentIndex;
    final hasMultiple = session.questions.length > 1;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final canGoBack = !session.isBusy && index > 0;
    final canAdvance = !session.isBusy && session.remainingMs > 0;

    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    if (hasMultiple) ...[
                      Tooltip(
                        message: 'Question précédente',
                        child: SizedBox(
                          width: 50,
                          height: 50,
                          child: OutlinedButton(
                            onPressed: canGoBack
                                ? () => _jumpTo(session, index - 1)
                                : null,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(50, 50),
                              shape: shape,
                            ),
                            child: const Icon(
                              LucideIcons.chevronLeft,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    if (!isLast) ...[
                      SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: session.isBusy
                              ? null
                              : () => _submit(session),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 50),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: shape,
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Terminer', maxLines: 1),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: canAdvance
                                ? () => _saveAndContinue(session)
                                : null,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 50),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shape: shape,
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Suivante', maxLines: 1),
                                  SizedBox(width: 6),
                                  Icon(LucideIcons.arrowRight, size: 17),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ] else
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: session.isBusy
                                ? null
                                : () => _submit(session),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 50),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              shape: shape,
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(LucideIcons.check, size: 18),
                                  SizedBox(width: 8),
                                  Text('Terminer', maxLines: 1),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultsScaffold(
    BuildContext context,
    AttemptSessionProvider session,
  ) {
    final result = session.result;
    final isCompleted = result.status == AttemptStatus.completed;
    final isPending = result.status == AttemptStatus.pendingReview;
    final score = result.score ?? 0;
    final maxScore = result.maxScore;
    final ratio = maxScore > 0 ? (score / maxScore).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).round();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(session.review ? 'Correction' : 'Résultats'),
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      body: Column(
        children: [
          Expanded(
            child: Board(
              title: '',
              maxWidth: 740,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Tag(
                        formatScoreLabel(
                          score: result.score,
                          maxScore: result.maxScore,
                          status: result.status,
                        ),
                        icon: isCompleted
                            ? LucideIcons.circleCheck
                            : LucideIcons.hourglass,
                        color: isCompleted
                            ? AppColors.tealBorder
                            : const Color(0xFFFDE68A),
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        result.title,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          Text(
                            '$percent %',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            '$score sur $maxScore points',
                            style: const TextStyle(
                              color: AppColors.navyMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          color: AppColors.teal,
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (isPending)
                  const Panel(
                    color: AppColors.warningSoft,
                    borderColor: Color(0xFFFCD34D),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.hourglass,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Le score affiché est provisoire.',
                            style: TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                SectionHeading(
                  'Détail des réponses (${session.questions.length})',
                  icon: LucideIcons.listChecks,
                ),
                for (final (i, question) in session.questions.indexed)
                  _buildAnswerCard(context, session, i, question),
              ],
            ),
          ),
          if (!session.review)
            Material(
              color: AppColors.surface,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 740),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Retour'),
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

  Widget _buildAnswerCard(
    BuildContext context,
    AttemptSessionProvider session,
    int displayIndex,
    QuestionModel question,
  ) {
    final mark = session.answerForQuestion(question.index ?? displayIndex);
    final answerText = question.type == QuestionType.open
        ? (mark.response.text ?? '')
        : mark.response.choices.map((i) => question.choices[i]).join(', ');
    final graded = mark.points != null;
    final fullPoints = graded && mark.points == question.points;
    final zeroPoints = graded && mark.points == 0;

    final (pillColor, pillBg) = !graded
        ? (AppColors.warning, AppColors.warningSoft)
        : fullPoints
        ? (AppColors.success, AppColors.successSoft)
        : zeroPoints
        ? (AppColors.danger, AppColors.dangerSoft)
        : (AppColors.tealDark, AppColors.tealSoft);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Q${displayIndex + 1}',
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  question.prompt,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 10),
              Tag(
                graded
                    ? '${mark.points} / ${question.points} pts'
                    : 'À corriger',
                color: pillColor,
                backgroundColor: pillBg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              answerText.trim().isEmpty ? 'Sans réponse' : answerText,
              style: TextStyle(
                color: answerText.trim().isEmpty
                    ? AppColors.slateMuted
                    : AppColors.navy,
                fontStyle: answerText.trim().isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
          ),
          if (mark.feedback case final String feedback
              when feedback.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.info,
                    size: 16,
                    color: AppColors.tealDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feedback,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (session.review && !graded) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: session.isBusy
                  ? null
                  : () => _grade(session, question),
              icon: const Icon(LucideIcons.penLine, size: 16),
              label: const Text('Corriger'),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestionStepper extends StatelessWidget {
  const _QuestionStepper({
    required this.count,
    required this.currentIndex,
    required this.isAnswered,
    required this.canJump,
    required this.onSelect,
  });

  final int count;
  final int currentIndex;
  final bool Function(int) isAnswered;
  final bool canJump;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final current = index == currentIndex;
          final answered = isAnswered(index);
          return Material(
            color: current
                ? AppColors.navy
                : answered
                ? AppColors.tealSoft
                : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(
                color: current
                    ? AppColors.navy
                    : answered
                    ? AppColors.tealBorder
                    : AppColors.border,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: canJump && !current ? () => onSelect(index) : null,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: current
                          ? Colors.white
                          : answered
                          ? AppColors.tealDark
                          : AppColors.slate,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
