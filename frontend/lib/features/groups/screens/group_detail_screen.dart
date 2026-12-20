import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_exporter.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../quizzes/providers/studio_provider.dart';
import '../models/group_models.dart';
import '../providers/groups_provider.dart';
import '../repositories/group_repository.dart';

class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({super.key, required this.initial});

  final StudyGroup initial;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => GroupDetailProvider(
        repository: context.read<GroupRepository>(),
        initial: initial,
      )..loadResults(),
      child: const _GroupDetailBody(),
    );
  }
}

class _GroupDetailBody extends StatelessWidget {
  const _GroupDetailBody();

  Future<void> _addMember(
    BuildContext context,
    GroupDetailProvider provider,
  ) async {
    final email = await showPromptDialog(
      context,
      'Ajouter un membre',
      'Adresse e-mail du compte',
    );
    if (!context.mounted || email == null) return;
    await runAction(context, () => provider.addMember(email));
  }

  Future<void> _assignQuiz(
    BuildContext context,
    GroupDetailProvider provider,
  ) => runAction(context, () async {
    final published = await context
        .read<StudioProvider>()
        .fetchPublishedDrafts();
    if (!context.mounted) return;
    if (published.isEmpty) {
      showNotice(
        context,
        'Publiez un quiz dans le Studio pour pouvoir l’assigner.',
      );
      return;
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('Choisir un quiz publié'),
        children: [
          for (final quiz in published)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, quiz.id),
              child: Text(quiz.content.title),
            ),
        ],
      ),
    );
    if (context.mounted && selected != null) {
      await provider.assignQuiz(selected);
    }
  });

  Future<void> _exportCsv(BuildContext context, GroupDetailProvider provider) =>
      runAction(context, () async {
        final bytes = await provider.downloadResultsCsv();
        if (!context.mounted) return;
        await exportFile(context, bytes, 'quizora-resultats.csv', 'text/csv');
      });

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupDetailProvider>(
      builder: (context, provider, _) {
        final group = provider.group;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Espace enseignant / Groupes'),
            shape: const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          body: Board(
            title: group.name,
            onRefresh: provider.loadResults,
            trailing: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: provider.isBusy
                      ? null
                      : () => _addMember(context, provider),
                  child: const Text('Ajouter un membre'),
                ),
                FilledButton(
                  onPressed: provider.isBusy
                      ? null
                      : () => _assignQuiz(context, provider),
                  child: const Text('Assigner un quiz'),
                ),
              ],
            ),
            children: [
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${group.members.length}',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            Text(
                              'Membres',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${group.assignments.length}',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            Text(
                              'Quiz assignés',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AdaptiveTiles(
                maxColumns: 2,
                minWidth: 310,
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeading(
                          'Membres',
                          icon: LucideIcons.users,
                        ),
                        if (group.members.isEmpty) const Text('Aucun membre.'),
                        for (final member in group.members)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: AvatarBadge(member.name, size: 34),
                            title: Text(
                              member.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(member.email),
                          ),
                      ],
                    ),
                  ),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeading(
                          'Quiz assignés',
                          icon: LucideIcons.clipboardList,
                        ),
                        if (group.assignments.isEmpty)
                          const Text('Aucun quiz assigné.'),
                        for (final assignment in group.assignments)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              LucideIcons.circleHelp,
                              size: 19,
                              color: AppColors.tealDark,
                            ),
                            title: Text(
                              assignment.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              SectionHeading(
                'Résultats',
                icon: LucideIcons.chartColumn,
                action: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RefreshActionButton(
                      isRefreshing: provider.resultsRefreshing,
                      onPressed: provider.loadResults,
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _exportCsv(context, provider),
                      icon: const Icon(LucideIcons.download, size: 17),
                      label: const Text('Exporter CSV'),
                    ),
                  ],
                ),
              ),
              StateSection(
                isLoading: provider.resultsLoading,
                error: provider.resultsError,
                onRetry: provider.loadResults,
                children: () => [
                  if (provider.results.isEmpty)
                    const EmptyState('Aucune tentative soumise.')
                  else
                    Panel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (i, row) in provider.results.indexed) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              title: Text(
                                row.participant,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(row.result.title),
                              trailing: Text(
                                formatScoreLabel(
                                  score: row.result.score,
                                  maxScore: row.result.maxScore,
                                  status: row.result.status,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.tealDark,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
