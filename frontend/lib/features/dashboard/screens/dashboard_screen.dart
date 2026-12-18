import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../attempts/providers/activity_provider.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../quizzes/models/quiz_models.dart';
import '../../quizzes/widgets/create_quiz_mode_sheet.dart';
import '../../quizzes/widgets/quiz_card.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _syncedUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().profile?.id;
      _syncedUserId = userId;
      if (userId != null) {
        context.read<DashboardProvider>().refresh(userId);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<AuthProvider>().profile?.id;
    if (userId != _syncedUserId) {
      _syncedUserId = userId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<DashboardProvider>().syncUser(userId);
        }
      });
    }
  }

  Future<void> _startQuiz(QuizSummary quiz) async {
    final activity = context.read<ActivityProvider>();
    final dashboard = context.read<DashboardProvider>();
    await runAction(context, () async {
      final attempt = await activity.startAttempt(quiz.id);
      if (!mounted) return;
      await context.pushNamed(
        AppRoutes.attempt,
        extra: AttemptRouteArgs(initial: attempt),
      );
      if (mounted) {
        activity.invalidate();
        await dashboard.refresh(context.read<AuthProvider>().profile?.id);
      }
    });
  }

  Future<void> _createQuiz() async {
    final mode = await showCreateQuizModeSheet(context);
    if (!mounted || mode == null) return;
    if (mode == CreateQuizMode.ai) {
      await context.pushNamed(AppRoutes.aiQuiz);
    } else {
      await context.pushNamed(AppRoutes.editor);
    }
    if (mounted) {
      await context.read<DashboardProvider>().refresh(
        context.read<AuthProvider>().profile?.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.select<AuthProvider, UserProfile?>(
      (a) => a.profile,
    );
    if (profile == null) return const SizedBox.shrink();

    final subtitle = switch (profile.role) {
      UserRole.participant =>
        'Prêt à réviser ou rejoindre une session en direct ?',
      UserRole.creator =>
        'Créez vos quiz, publiez-les et animez des sessions en direct.',
      UserRole.teacher =>
        'Suivez vos classes, créez des quiz et corrigez les copies.',
    };

    return Consumer<DashboardProvider>(
      builder: (context, dashboard, _) {
        final compactMobile = MediaQuery.sizeOf(context).width < 680;
        return Board(
          title: '',
          maxWidth: 1120,
          onRefresh: () => dashboard.refresh(profile.id),
          children: [
            _GreetingHeader(
              name: profile.name,
              roleLabel: profile.role.label,
              subtitle: subtitle,
              isRefreshing: dashboard.isRefreshing,
              onRefresh: () => dashboard.refresh(profile.id),
            ),
            const SizedBox(height: 16),
            _PrimaryActionBanner(
              role: profile.role,
              onCreateQuiz: _createQuiz,
              onJoinLive: () => context.goNamed(AppRoutes.live),
            ),
            const SizedBox(height: 12),
            _QuickActionGrid(
              role: profile.role,
              onExplore: () => context.goNamed(AppRoutes.library),
              onLive: () => context.goNamed(AppRoutes.live),
              onActivity: () => context.goNamed(AppRoutes.activity),
              onStudio: () => context.goNamed(AppRoutes.studio),
              onGroups: () => context.pushNamed(AppRoutes.groups),
            ),
            const SizedBox(height: 16),
            StateSection(
              isLoading: dashboard.activityLoading,
              error: dashboard.activityError,
              onRetry: dashboard.loadPersonalActivity,
              children: () {
                final rate = dashboard.globalSuccessRatePercent;
                return [
                  _ProgressStrip(
                    completed: dashboard.completedAttemptsCount,
                    successRate: rate == null ? '—' : '$rate %',
                    rooms: dashboard.rooms.length,
                  ),
                ];
              },
            ),
            const SizedBox(height: 6),
            SplitPanels(
              breakpoint: 880,
              main: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeading(
                    'Quiz populaires',
                    icon: LucideIcons.compass,
                    action: TextButton(
                      onPressed: () => context.goNamed(AppRoutes.library),
                      child: const Text('Voir tout'),
                    ),
                  ),
                  StateSection(
                    isLoading: dashboard.popularLoading,
                    error: dashboard.popularError,
                    onRetry: dashboard.loadPopular,
                    children: () => [
                      if (dashboard.popularQuizzes.isEmpty)
                        EmptyState(
                          'Aucun quiz public disponible pour le moment.',
                          icon: LucideIcons.bookOpen,
                          action: profile.role.canAuthor
                              ? OutlinedButton.icon(
                                  onPressed: _createQuiz,
                                  icon: const Icon(LucideIcons.plus, size: 17),
                                  label: const Text('Créer un quiz'),
                                )
                              : null,
                        )
                      else if (compactMobile)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (index, quiz)
                                  in dashboard.popularQuizzes
                                      .take(4)
                                      .indexed) ...[
                                if (index > 0) const SizedBox(width: 12),
                                SizedBox(
                                  width: 256,
                                  child: QuizCard(
                                    quiz: quiz,
                                    compact: true,
                                    onStart: () => _startQuiz(quiz),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        AdaptiveTiles(
                          minWidth: 230,
                          maxColumns: 2,
                          children: [
                            for (final quiz in dashboard.popularQuizzes.take(4))
                              QuizCard(
                                quiz: quiz,
                                compact: true,
                                onStart: () => _startQuiz(quiz),
                              ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
              side: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeading(
                    'Activité récente',
                    icon: LucideIcons.history,
                    action: TextButton(
                      onPressed: () => context.goNamed(AppRoutes.activity),
                      child: const Text('Historique'),
                    ),
                  ),
                  StateSection(
                    isLoading: dashboard.activityLoading,
                    error: dashboard.activityError,
                    onRetry: dashboard.loadPersonalActivity,
                    children: () => [
                      if (dashboard.attempts.isEmpty)
                        EmptyState(
                          'Vos tentatives récentes apparaîtront ici.',
                          icon: LucideIcons.history,
                          action: TextButton(
                            onPressed: () => context.goNamed(AppRoutes.library),
                            child: const Text('Explorer les quiz'),
                          ),
                        )
                      else
                        Panel(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final (i, item)
                                  in dashboard.attempts.take(4).indexed) ...[
                                if (i > 0) const Divider(height: 1),
                                ListTile(
                                  leading: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppColors.tealSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      LucideIcons.circleCheck,
                                      size: 18,
                                      color: AppColors.tealDark,
                                    ),
                                  ),
                                  title: Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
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
                                    ].where((v) => v.isNotEmpty).join(' · '),
                                  ),
                                  trailing: const Icon(
                                    LucideIcons.chevronRight,
                                    size: 18,
                                  ),
                                  onTap: () =>
                                      context.goNamed(AppRoutes.activity),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SectionHeading(
                    'Classement récent',
                    icon: LucideIcons.trophy,
                  ),
                  StateSection(
                    isLoading: dashboard.rankingLoading,
                    error: dashboard.rankingError,
                    onRetry: dashboard.loadPersonalActivity,
                    children: () => [
                      if (dashboard.recentLeaderboard.isEmpty)
                        const EmptyState(
                          'Aucune compétition terminée.',
                          icon: LucideIcons.trophy,
                        )
                      else
                        Panel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              for (final row
                                  in dashboard.recentLeaderboard.take(5))
                                ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  leading: AvatarBadge(row.name, size: 30),
                                  title: Text(
                                    row.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text('Rang ${row.rank}'),
                                  selected: row.participantId == profile.id,
                                  selectedTileColor: AppColors.tealSoft,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  trailing: Text(
                                    '${row.score} pts',
                                    style: const TextStyle(
                                      color: AppColors.tealDark,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({
    required this.name,
    required this.roleLabel,
    required this.subtitle,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final String name;
  final String roleLabel;
  final String subtitle;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Bonjour, $name',
                style: textTheme.headlineMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Tag(roleLabel, icon: LucideIcons.shieldCheck),
            const SizedBox(width: 8),
            RefreshActionButton(
              isRefreshing: isRefreshing,
              onPressed: onRefresh,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: textTheme.bodyMedium),
      ],
    );
  }
}

class _PrimaryActionBanner extends StatelessWidget {
  const _PrimaryActionBanner({
    required this.role,
    required this.onCreateQuiz,
    required this.onJoinLive,
  });

  final UserRole role;
  final VoidCallback onCreateQuiz;
  final VoidCallback onJoinLive;

  @override
  Widget build(BuildContext context) {
    final canAuthor = role.canAuthor;
    final action = canAuthor ? onCreateQuiz : onJoinLive;
    return Material(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  canAuthor ? LucideIcons.squarePen : LucideIcons.zap,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      canAuthor ? 'Créer un quiz' : 'Rejoindre un direct',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      canAuthor
                          ? 'Créez avec l’IA ou rédigez vos questions manuellement.'
                          : 'Entrez le code d’un salon pour jouer en temps réel.',
                      style: const TextStyle(
                        color: AppColors.navyMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: action,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Text(canAuthor ? 'Nouveau' : 'Rejoindre'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  const _QuickActionGrid({
    required this.role,
    required this.onExplore,
    required this.onLive,
    required this.onActivity,
    required this.onStudio,
    required this.onGroups,
  });

  final UserRole role;
  final VoidCallback onExplore;
  final VoidCallback onLive;
  final VoidCallback onActivity;
  final VoidCallback onStudio;
  final VoidCallback onGroups;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickTileData(
        icon: LucideIcons.compass,
        label: 'Explorer les quiz',
        onTap: onExplore,
      ),
      if (role.canAuthor)
        _QuickTileData(icon: LucideIcons.zap, label: 'Direct', onTap: onLive),
      if (role.isTeacher)
        _QuickTileData(
          icon: LucideIcons.users,
          label: 'Mes groupes',
          onTap: onGroups,
        ),
      if (role.canAuthor)
        _QuickTileData(
          icon: LucideIcons.squarePen,
          label: 'Ouvrir le studio',
          onTap: onStudio,
        ),
      _QuickTileData(
        icon: LucideIcons.chartColumn,
        label: 'Mes résultats',
        onTap: onActivity,
      ),
    ];

    return AdaptiveTiles(
      minWidth: 155,
      maxColumns: actions.length.clamp(2, 4),
      children: [
        for (final item in actions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: item.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.tealSoft,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          item.icon,
                          size: 17,
                          color: AppColors.tealDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 16,
                        color: AppColors.slateMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _QuickTileData {
  const _QuickTileData({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({
    required this.completed,
    required this.successRate,
    required this.rooms,
  });

  final int completed;
  final String successRate;
  final int rooms;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _statCell(
              context,
              icon: LucideIcons.circleCheck,
              value: '$completed',
              label: 'Quiz terminés',
            ),
            const VerticalDivider(width: 20),
            _statCell(
              context,
              icon: LucideIcons.target,
              value: successRate,
              label: 'Réussite',
            ),
            const VerticalDivider(width: 20),
            _statCell(
              context,
              icon: LucideIcons.radio,
              value: '$rooms',
              label: 'Salons',
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCell(
    BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
  }) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.tealDark),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}
