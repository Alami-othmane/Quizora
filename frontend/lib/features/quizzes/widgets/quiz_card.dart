import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';
import '../models/quiz_models.dart';

class QuizCard extends StatelessWidget {
  const QuizCard({
    super.key,
    required this.quiz,
    required this.onStart,
    this.compact = false,
  });

  final QuizSummary quiz;
  final VoidCallback onStart;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width <= 600;
    final (difficultyColor, difficultyBg) = switch (quiz.difficulty) {
      QuizDifficulty.hard => (AppColors.danger, AppColors.dangerSoft),
      QuizDifficulty.medium => (AppColors.warning, AppColors.warningSoft),
      QuizDifficulty.easy => (AppColors.success, AppColors.successSoft),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                QuizArtwork(
                  quiz.subject,
                  title: quiz.title,
                  height: compact ? 104 : 134,
                  radius: 0,
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: difficultyBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: difficultyColor.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      quiz.difficulty.label,
                      style: TextStyle(
                        color: difficultyColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 14 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Tag(
                      quiz.subject,
                      backgroundColor: AppColors.tealSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    quiz.title,
                    maxLines: narrow ? null : 2,
                    overflow: narrow
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.navy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!compact && quiz.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      quiz.description,
                      maxLines: narrow ? null : 2,
                      overflow: narrow
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _QuizFact(
                          LucideIcons.circleHelp,
                          '${quiz.questionCount} questions',
                        ),
                        _QuizFact(
                          LucideIcons.clock,
                          '${quiz.durationSeconds} s',
                        ),
                        if (!compact)
                          _QuizFact(
                            LucideIcons.rotateCcw,
                            '${quiz.maxAttempts} tentative(s)',
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: const Icon(LucideIcons.play, size: 15),
                    label: const Text('Commencer'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizFact extends StatelessWidget {
  const _QuizFact(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13.5, color: AppColors.tealDark),
      const SizedBox(width: 5),
      Text(
        text,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w500),
      ),
    ],
  );
}
