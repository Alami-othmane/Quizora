import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/attempt_models.dart';
import '../providers/activity_provider.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ActivityProvider>().load();
    });
  }

  Future<void> _openAssignment(AssignmentItem item) =>
      runAction(context, () async {
        final activity = context.read<ActivityProvider>();
        final view = await activity.startAttempt(
          item.quizId,
          assignmentId: item.id,
        );
        if (!mounted) return;
        await context.pushNamed(
          AppRoutes.attempt,
          extra: AttemptRouteArgs(initial: view),
        );
        if (mounted) {
          try {
            context.read<DashboardProvider>().invalidate();
          } on ProviderNotFoundException {
            // Optional provider in isolated tests.
          }
          await activity.load();
        }
      });

  Future<void> _openAttempt(AttemptResult item) => runAction(context, () async {
    final activity = context.read<ActivityProvider>();
    final view = await activity.fetchAttempt(item.id);
    if (!mounted) return;
    await context.pushNamed(
      AppRoutes.attempt,
      extra: AttemptRouteArgs(initial: view),
    );
    if (mounted) {
      try {
        context.read<DashboardProvider>().invalidate();
      } on ProviderNotFoundException {
        // Optional provider in isolated tests.
      }
      await activity.load();
    }
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ActivityProvider>(
      builder: (context, activity, _) => Board(
        title: 'Mon activité',
        caption: 'Retrouvez vos devoirs assignés et vos résultats.',
        onRefresh: activity.load,
        trailing: RefreshActionButton(
          isRefreshing: activity.isRefreshing,
          onPressed: activity.load,
        ),
        children: [
          StateSection(
            isLoading: activity.isLoading,
            error: activity.error,
            onRetry: activity.load,
            children: () => [
              const SectionHeading(
                'Quiz assignés',
                icon: LucideIcons.clipboardList,
              ),
              if (activity.assignments.isEmpty)
                const EmptyState(
                  'Aucun quiz assigné.',
                  icon: LucideIcons.clipboardList,
                )
              else
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, item) in activity.assignments.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            LucideIcons.clipboardList,
                            size: 19,
                            color: AppColors.tealDark,
                          ),
                          title: Text(
                            item.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(
                            LucideIcons.chevronRight,
                            size: 18,
                          ),
                          onTap: () => _openAssignment(item),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              const SectionHeading('Historique', icon: LucideIcons.history),
              if (activity.attempts.isEmpty)
                EmptyState(
                  'Vos tentatives apparaîtront ici.',
                  icon: LucideIcons.history,
                  action: OutlinedButton.icon(
                    onPressed: () => context.goNamed(AppRoutes.library),
                    icon: const Icon(LucideIcons.compass, size: 17),
                    label: const Text('Explorer les quiz'),
                  ),
                )
              else
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, item) in activity.attempts.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: _statusIcon(item.status),
                          title: Text(
                            item.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            [
                              formatScoreLabel(
                                score: item.score,
                                maxScore: item.maxScore,
                                status: item.status,
                              ),
                              formatActivityDate(
                                item.submittedAt,
                                item.startedAt,
                              ),
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _statusTag(item.status),
                              const SizedBox(width: 4),
                              const Icon(LucideIcons.chevronRight, size: 18),
                            ],
                          ),
                          onTap: () => _openAttempt(item),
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
  }

  Widget _statusIcon(AttemptStatus status) => switch (status) {
    AttemptStatus.completed => const Icon(
      LucideIcons.circleCheck,
      size: 20,
      color: AppColors.success,
    ),
    AttemptStatus.pendingReview => const Icon(
      LucideIcons.hourglass,
      size: 20,
      color: AppColors.warning,
    ),
    AttemptStatus.active => const Icon(
      LucideIcons.play,
      size: 20,
      color: AppColors.tealDark,
    ),
  };

  Widget _statusTag(AttemptStatus status) => switch (status) {
    AttemptStatus.completed => Tag(
      status.label,
      color: AppColors.success,
      backgroundColor: AppColors.successSoft,
    ),
    AttemptStatus.pendingReview => Tag(
      status.label,
      color: AppColors.warning,
      backgroundColor: AppColors.warningSoft,
    ),
    AttemptStatus.active => Tag(
      status.label,
      color: AppColors.tealDark,
      backgroundColor: AppColors.tealSoft,
    ),
  };
}
