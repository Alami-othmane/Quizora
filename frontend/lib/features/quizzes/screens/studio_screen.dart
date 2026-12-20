import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/file_exporter.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../attempts/models/attempt_models.dart';
import '../../attempts/providers/activity_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../groups/providers/groups_provider.dart';
import '../../live/providers/live_provider.dart';
import '../models/quiz_models.dart';
import '../providers/library_provider.dart';
import '../providers/studio_provider.dart';
import '../widgets/create_quiz_mode_sheet.dart';

enum _StudioSection { quizzes, reviews }

enum _DraftFilter { all, published, drafts }

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  _StudioSection _section = _StudioSection.quizzes;
  _DraftFilter _filter = _DraftFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<StudioProvider>().load();
    });
  }

  void _invalidateCatalog() {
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
  }

  Future<void> _openEditor([QuizDraft? draft]) async {
    await context.pushNamed(AppRoutes.editor, extra: draft);
    if (mounted) {
      _invalidateCatalog();
      await context.read<StudioProvider>().load();
    }
  }

  Future<void> _createNewQuiz() async {
    final mode = await showCreateQuizModeSheet(context);
    if (!mounted || mode == null) return;
    if (mode == CreateQuizMode.ai) {
      await context.pushNamed(AppRoutes.aiQuiz);
    } else {
      await context.pushNamed(AppRoutes.editor);
    }
    if (mounted) {
      _invalidateCatalog();
      await context.read<StudioProvider>().load();
    }
  }

  Future<void> _openAssistance(QuizDraft draft) async {
    await context.pushNamed(AppRoutes.assistance, extra: draft);
    if (mounted) await context.read<StudioProvider>().load();
  }

  Future<void> _togglePublish(QuizDraft draft) => runAction(context, () async {
    await context.read<StudioProvider>().togglePublication(draft);
    if (mounted) _invalidateCatalog();
  });

  Future<void> _share(QuizDraft draft) => showQuizShareDialog(
    context,
    context.read<ApiClient>(),
    draft.shareCode ?? '',
  );

  Future<void> _hostLive(QuizDraft draft) async {
    final duration = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _HostLiveSheet(quizTitle: draft.content.title),
    );
    if (!mounted || duration == null) return;
    await runAction(context, () async {
      final auth = context.read<AuthProvider>();
      final liveRooms = context.read<LiveRoomsProvider>();
      await auth.refreshProfile();
      final room = await liveRooms.createRoom(
        quizId: draft.id,
        questionSeconds: duration,
      );
      if (!mounted) return;
      await context.pushNamed(
        AppRoutes.liveRoom,
        extra: LiveRoomRouteArgs(initial: room),
      );
    });
  }

  void _invalidateRelatedData() {
    _invalidateCatalog();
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

  Future<void> _deleteDraft(QuizDraft draft) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Supprimer le quiz ?',
      message:
          '« ${draft.content.title} » ainsi que ses versions publiées, tentatives, devoirs et salons en direct associés seront définitivement supprimés.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (!mounted || !confirmed) return;
    final ok = await runAction(context, () async {
      await context.read<StudioProvider>().deleteQuiz(draft.id);
      if (mounted) _invalidateRelatedData();
    });
    if (ok && mounted) {
      showNotice(context, 'Quiz supprimé.');
    }
  }

  Future<void> _openActionsSheet(QuizDraft draft) async {
    final action = await showModalBottomSheet<_DraftAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DraftActionsSheet(draft: draft),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _DraftAction.edit:
        await _openEditor(draft);
      case _DraftAction.assistance:
        await _openAssistance(draft);
      case _DraftAction.hostLive:
        await _hostLive(draft);
      case _DraftAction.share:
        await _share(draft);
      case _DraftAction.togglePublish:
        await _togglePublish(draft);
      case _DraftAction.delete:
        await _deleteDraft(draft);
    }
  }

  Future<void> _openReview(ReviewItem row) => runAction(context, () async {
    final view = await context.read<ActivityProvider>().fetchReview(
      row.result.id,
    );
    if (!mounted) return;
    await context.pushNamed(
      AppRoutes.attempt,
      extra: AttemptRouteArgs(initial: view, review: true),
    );
    if (mounted) await context.read<StudioProvider>().load();
  });

  List<QuizDraft> _filteredDrafts(List<QuizDraft> drafts) => switch (_filter) {
    _DraftFilter.all => drafts,
    _DraftFilter.published => drafts.where((d) => d.published).toList(),
    _DraftFilter.drafts => drafts.where((d) => !d.published).toList(),
  };

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.select<AuthProvider, bool>((a) => a.isTeacher);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 600;
    final wide = screenWidth >= 900;
    final horizontal = compact ? 16.0 : 28.0;

    return Consumer<StudioProvider>(
      builder: (context, studio, _) {
        final draftsCount = studio.drafts.length - studio.publishedCount;
        final visibleDrafts = _filteredDrafts(studio.drafts);

        return ColoredBox(
          color: AppColors.canvas,
          child: RefreshIndicator(
            color: AppColors.teal,
            backgroundColor: AppColors.surface,
            onRefresh: studio.load,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 40),
                  children: [
                    _buildHeader(
                      context,
                      isTeacher: isTeacher,
                      compact: compact,
                      isRefreshing: studio.isRefreshing,
                      onRefresh: studio.load,
                    ),
                    const SizedBox(height: 16),
                    StateSection(
                      isLoading: studio.isLoading,
                      error: studio.error,
                      onRetry: studio.load,
                      children: () => [
                        _buildStatsStrip(
                          context,
                          total: studio.drafts.length,
                          published: studio.publishedCount,
                          pendingReviews: studio.reviews.length,
                          wide: wide,
                        ),
                        if (!wide) ...[
                          const SizedBox(height: 4),
                          _buildSectionSwitcher(
                            quizCount: studio.drafts.length,
                            reviewCount: studio.reviews.length,
                          ),
                          const SizedBox(height: 14),
                          if (_section == _StudioSection.quizzes)
                            _buildQuizzesSection(
                              context,
                              studio: studio,
                              visibleDrafts: visibleDrafts,
                              draftsCount: draftsCount,
                              showHeading: false,
                            )
                          else
                            _buildReviewsSection(
                              context,
                              reviews: studio.reviews,
                              showHeading: false,
                            ),
                        ] else
                          SplitPanels(
                            breakpoint: 900,
                            main: _buildQuizzesSection(
                              context,
                              studio: studio,
                              visibleDrafts: visibleDrafts,
                              draftsCount: draftsCount,
                              showHeading: true,
                            ),
                            side: _buildReviewsSection(
                              context,
                              reviews: studio.reviews,
                              showHeading: true,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required bool isTeacher,
    required bool compact,
    required bool isRefreshing,
    required VoidCallback onRefresh,
  }) {
    final typography = Theme.of(context).textTheme;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Studio', style: typography.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Créez, publiez et animez vos quiz.',
                      style: typography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RefreshActionButton(
                isRefreshing: isRefreshing,
                onPressed: onRefresh,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _createNewQuiz,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      shape: buttonShape,
                    ),
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Nouveau quiz', maxLines: 1),
                    ),
                  ),
                ),
              ),
              if (isTeacher) ...[
                const SizedBox(width: 10),
                SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () => context.pushNamed(AppRoutes.groups),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: buttonShape,
                    ),
                    icon: const Icon(LucideIcons.users, size: 17),
                    label: const Text('Groupes', maxLines: 1),
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.md,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Studio', style: typography.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Créez, publiez et animez vos quiz.',
              style: typography.bodyLarge,
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RefreshActionButton(
              isRefreshing: isRefreshing,
              onPressed: onRefresh,
            ),
            if (isTeacher)
              OutlinedButton.icon(
                onPressed: () => context.pushNamed(AppRoutes.groups),
                icon: const Icon(LucideIcons.users, size: 17),
                label: const Text('Groupes'),
              ),
            FilledButton.icon(
              onPressed: _createNewQuiz,
              icon: const Icon(LucideIcons.plus, size: 17),
              label: const Text('Nouveau quiz'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsStrip(
    BuildContext context, {
    required int total,
    required int published,
    required int pendingReviews,
    required bool wide,
  }) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _studioStat(
              label: 'Quiz',
              value: '$total',
              color: AppColors.navy,
              onTap: () => setState(() {
                _section = _StudioSection.quizzes;
                _filter = _DraftFilter.all;
              }),
            ),
            const VerticalDivider(width: 16),
            _studioStat(
              label: 'Publiés',
              value: '$published',
              color: AppColors.tealDark,
              onTap: () => setState(() {
                _section = _StudioSection.quizzes;
                _filter = _DraftFilter.published;
              }),
            ),
            const VerticalDivider(width: 16),
            _studioStat(
              label: 'À corriger',
              value: '$pendingReviews',
              color: pendingReviews > 0
                  ? AppColors.warning
                  : AppColors.slateMuted,
              onTap: wide
                  ? null
                  : () => setState(() => _section = _StudioSection.reviews),
            ),
          ],
        ),
      ),
    );
  }

  Widget _studioStat({
    required String label,
    required String value,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionSwitcher({
    required int quizCount,
    required int reviewCount,
  }) {
    return SegmentedButton<_StudioSection>(
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.navy;
          return AppColors.surface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppColors.slate;
        }),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        ),
      ),
      segments: [
        ButtonSegment<_StudioSection>(
          value: _StudioSection.quizzes,
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.bookOpen, size: 16),
                const SizedBox(width: 6),
                Text('Mes quiz ($quizCount)', maxLines: 1),
              ],
            ),
          ),
        ),
        ButtonSegment<_StudioSection>(
          value: _StudioSection.reviews,
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.listChecks, size: 16),
                const SizedBox(width: 6),
                Text('À corriger ($reviewCount)', maxLines: 1),
              ],
            ),
          ),
        ),
      ],
      selected: {_section},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) {
          setState(() => _section = selection.first);
        }
      },
    );
  }

  Widget _buildQuizzesSection(
    BuildContext context, {
    required StudioProvider studio,
    required List<QuizDraft> visibleDrafts,
    required int draftsCount,
    required bool showHeading,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeading)
          const SectionHeading('Mes quiz', icon: LucideIcons.bookOpen),
        if (studio.drafts.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(
                  label: 'Tous (${studio.drafts.length})',
                  selected: _filter == _DraftFilter.all,
                  onSelected: () => setState(() => _filter = _DraftFilter.all),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  label: 'Publiés (${studio.publishedCount})',
                  selected: _filter == _DraftFilter.published,
                  onSelected: () =>
                      setState(() => _filter = _DraftFilter.published),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  label: 'Brouillons ($draftsCount)',
                  selected: _filter == _DraftFilter.drafts,
                  onSelected: () =>
                      setState(() => _filter = _DraftFilter.drafts),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (studio.drafts.isEmpty)
          EmptyState(
            'Créez votre premier quiz pour le publier ou animer un salon.',
            icon: LucideIcons.squarePen,
            action: FilledButton.icon(
              onPressed: _createNewQuiz,
              icon: const Icon(LucideIcons.plus, size: 17),
              label: const Text('Créer mon premier quiz'),
            ),
          )
        else if (visibleDrafts.isEmpty)
          EmptyState(
            _filter == _DraftFilter.published
                ? 'Aucun quiz publié pour le moment.'
                : 'Aucun brouillon en cours.',
            icon: LucideIcons.filter,
            action: TextButton(
              onPressed: () => setState(() => _filter = _DraftFilter.all),
              child: const Text('Afficher tous les quiz'),
            ),
          )
        else
          AdaptiveTiles(
            minWidth: 300,
            maxColumns: 2,
            children: [
              for (final draft in visibleDrafts)
                _StudioDraftCard(
                  draft: draft,
                  onEdit: () => _openEditor(draft),
                  onPublish: () => _togglePublish(draft),
                  onShare: () => _share(draft),
                  onMore: () => _openActionsSheet(draft),
                ),
            ],
          ),
      ],
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.tealSoft,
      side: BorderSide(
        color: selected ? AppColors.tealBorder : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.tealDark : AppColors.slate,
        fontSize: 13,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildReviewsSection(
    BuildContext context, {
    required List<ReviewItem> reviews,
    required bool showHeading,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeading)
          const SectionHeading(
            'Réponses à corriger',
            icon: LucideIcons.listChecks,
          ),
        if (reviews.isEmpty)
          const EmptyState(
            'Aucune correction en attente.',
            icon: LucideIcons.listChecks,
          )
        else
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, row) in reviews.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        LucideIcons.clipboardCheck,
                        color: AppColors.warning,
                        size: 19,
                      ),
                    ),
                    title: Text(
                      row.result.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                    subtitle: Row(
                      children: [
                        const Icon(
                          LucideIcons.user,
                          size: 13,
                          color: AppColors.slateMuted,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            row.participant,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    trailing: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tag(
                          'Corriger',
                          color: AppColors.tealDark,
                          backgroundColor: AppColors.tealSoft,
                        ),
                        SizedBox(width: 4),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 18,
                          color: AppColors.slateMuted,
                        ),
                      ],
                    ),
                    onTap: () => _openReview(row),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _StudioDraftCard extends StatelessWidget {
  const _StudioDraftCard({
    required this.draft,
    required this.onEdit,
    required this.onPublish,
    required this.onShare,
    required this.onMore,
  });

  final QuizDraft draft;
  final VoidCallback onEdit;
  final VoidCallback onPublish;
  final VoidCallback onShare;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final data = draft.content;
    final published = draft.published;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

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
            InkWell(
              onTap: onEdit,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      QuizArtwork(
                        data.subject,
                        title: data.title,
                        height: 108,
                        radius: 0,
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: _OverlayPill(
                          label: published ? 'Publié' : 'Brouillon',
                          icon: published
                              ? LucideIcons.circleCheck
                              : LucideIcons.filePen,
                          color: published
                              ? AppColors.success
                              : AppColors.warning,
                          backgroundColor: published
                              ? AppColors.successSoft
                              : AppColors.warningSoft,
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: _OverlayPill(
                          label: data.visibility.label,
                          icon: data.visibility == QuizVisibility.private
                              ? LucideIcons.lock
                              : LucideIcons.globe,
                          color: AppColors.navy,
                          backgroundColor: AppColors.surface.withValues(
                            alpha: 0.94,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Tag(data.subject, backgroundColor: AppColors.tealSoft),
                        const SizedBox(height: 8),
                        Text(
                          data.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.navy,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              _MetaItem(
                                icon: LucideIcons.circleHelp,
                                label: '${data.questions.length} question(s)',
                              ),
                              _MetaItem(
                                icon: LucideIcons.clock,
                                label: '${data.durationSeconds} s',
                              ),
                              _MetaItem(
                                icon: LucideIcons.gauge,
                                label: data.difficulty.label,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: FilledButton.tonal(
                        onPressed: onEdit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.tealSoft,
                          foregroundColor: AppColors.tealDark,
                          minimumSize: const Size(0, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: buttonShape,
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.pencil, size: 15),
                              SizedBox(width: 6),
                              Text('Modifier', maxLines: 1),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: published ? onShare : onPublish,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: buttonShape,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                published
                                    ? LucideIcons.share2
                                    : LucideIcons.globe,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                published ? 'Partager' : 'Publier',
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Plus d’actions',
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: onMore,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(46, 46),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: buttonShape,
                        ),
                        child: const Icon(LucideIcons.ellipsis, size: 18),
                      ),
                    ),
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

class _OverlayPill extends StatelessWidget {
  const _OverlayPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: AppColors.slateMuted),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.slate,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

enum _DraftAction { edit, assistance, hostLive, share, togglePublish, delete }

class _DraftActionsSheet extends StatelessWidget {
  const _DraftActionsSheet({required this.draft});

  final QuizDraft draft;

  @override
  Widget build(BuildContext context) {
    final published = draft.published;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.content.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${draft.content.subject} · ${draft.content.questions.length} question(s)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 6),
            if (published)
              _sheetTile(
                context,
                icon: LucideIcons.zap,
                iconColor: AppColors.tealDark,
                iconBg: AppColors.tealSoft,
                title: 'Ouvrir un salon en direct',
                subtitle: 'Animez une session en temps réel avec un code',
                action: _DraftAction.hostLive,
              ),
            _sheetTile(
              context,
              icon: LucideIcons.sparkles,
              iconColor: AppColors.navy,
              iconBg: AppColors.surfaceSubtle,
              title: 'Importer ou générer',
              subtitle: 'Import Excel/PDF ou génération assistée par IA',
              action: _DraftAction.assistance,
            ),
            _sheetTile(
              context,
              icon: LucideIcons.pencil,
              iconColor: AppColors.navy,
              iconBg: AppColors.surfaceSubtle,
              title: 'Modifier le quiz',
              subtitle: 'Éditer les questions, points et paramètres',
              action: _DraftAction.edit,
            ),
            if (published)
              _sheetTile(
                context,
                icon: LucideIcons.share2,
                iconColor: AppColors.navy,
                iconBg: AppColors.surfaceSubtle,
                title: 'Partager le quiz',
                subtitle: 'Copier le code ou le lien d’accès',
                action: _DraftAction.share,
              ),
            _sheetTile(
              context,
              icon: published ? LucideIcons.eyeOff : LucideIcons.globe,
              iconColor: published ? AppColors.warning : AppColors.success,
              iconBg: published ? AppColors.warningSoft : AppColors.successSoft,
              title: published ? 'Dépublier' : 'Publier le quiz',
              subtitle: published
                  ? 'Repasser en brouillon sans supprimer les questions'
                  : 'Rendre le quiz disponible aux participants',
              action: _DraftAction.togglePublish,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Divider(height: 1),
            ),
            _sheetTile(
              context,
              icon: LucideIcons.trash2,
              iconColor: AppColors.danger,
              iconBg: AppColors.dangerSoft,
              title: 'Supprimer le quiz',
              titleColor: AppColors.danger,
              subtitle: 'Effacer définitivement ce quiz et son historique',
              action: _DraftAction.delete,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    Color titleColor = AppColors.navy,
    required String subtitle,
    required _DraftAction action,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 19, color: iconColor),
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, color: titleColor),
      ),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      onTap: () => Navigator.of(context).pop(action),
    );
  }
}

class _HostLiveSheet extends StatefulWidget {
  const _HostLiveSheet({required this.quizTitle});

  final String quizTitle;

  @override
  State<_HostLiveSheet> createState() => _HostLiveSheetState();
}

class _HostLiveSheetState extends State<_HostLiveSheet> {
  static const _presets = [15, 30, 45, 60];

  final _controller = TextEditingController(text: '30');
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectPreset(int seconds) {
    setState(() {
      _controller.text = '$seconds';
      _errorText = null;
    });
  }

  void _submit() {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 5 || value > 180) {
      setState(() {
        _errorText = 'Saisissez une durée comprise entre 5 et 180 secondes.';
      });
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final selected = int.tryParse(_controller.text.trim());
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      LucideIcons.zap,
                      color: AppColors.tealDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ouvrir un salon en direct',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          widget.quizTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Durée par question',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: AppColors.navy),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _presets)
                    ChoiceChip(
                      label: Text('$preset s'),
                      selected: selected == preset,
                      showCheckmark: false,
                      onSelected: (_) => _selectPreset(preset),
                      backgroundColor: AppColors.canvas,
                      selectedColor: AppColors.tealSoft,
                      side: BorderSide(
                        color: selected == preset
                            ? AppColors.tealBorder
                            : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        color: selected == preset
                            ? AppColors.tealDark
                            : AppColors.slate,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Secondes par question (5 à 180)',
                  suffixText: 'sec',
                  errorText: _errorText,
                ),
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  } else {
                    setState(() {});
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(LucideIcons.zap, size: 18),
                  label: const Text('Ouvrir le salon'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
