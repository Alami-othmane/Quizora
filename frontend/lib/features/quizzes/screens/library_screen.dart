import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../attempts/providers/activity_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/quiz_models.dart';
import '../providers/library_provider.dart';
import '../widgets/quiz_card.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.shareCode});

  final String? shareCode;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final library = context.read<LibraryProvider>();
      _search.text = library.query;
      if (widget.shareCode != null && library.sharedCode != widget.shareCode) {
        library.openSharedCode(widget.shareCode!);
      } else {
        library.refresh();
      }
    });
  }

  @override
  void didUpdateWidget(covariant LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shareCode != null && widget.shareCode != oldWidget.shareCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<LibraryProvider>().openSharedCode(widget.shareCode!);
        }
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet(LibraryProvider library) async {
    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LibraryFilterSheet(
        initialSubject: library.subject,
        initialDifficulty: library.difficulty,
        initialPopular: library.popular,
      ),
    );
    if (!mounted || result == null) return;
    if (result.reset) {
      _search.clear();
      await library.resetFilters();
    } else {
      await library.applyFilters(
        query: _search.text,
        subject: result.subject,
        difficulty: result.difficulty,
        popular: result.popular,
      );
    }
  }

  Future<void> _openShareCodeSheet(LibraryProvider library) async {
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ShareCodeSheet(),
    );
    if (mounted && code != null) {
      await library.openSharedCode(code);
    }
  }

  Future<void> _startQuiz(QuizSummary quiz) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      final authenticated = await context.pushNamed<bool>(
        AppRoutes.auth,
        queryParameters: const {'return': 'true'},
      );
      if (!mounted || authenticated != true || !auth.isAuthenticated) return;
    }
    final sharedCode = context.read<LibraryProvider>().sharedCode;
    final activity = context.read<ActivityProvider>();
    await runAction(context, () async {
      final attempt = await activity.startAttempt(
        quiz.id,
        shareCode: sharedCode,
      );
      if (!mounted) return;
      await context.pushNamed(
        AppRoutes.attempt,
        extra: AttemptRouteArgs(initial: attempt),
      );
      if (mounted) {
        activity.invalidate();
        try {
          context.read<DashboardProvider>().invalidate();
        } on ProviderNotFoundException {
          // Optional provider in isolated tests.
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.select<AuthProvider, bool>(
      (a) => a.isAuthenticated,
    );

    return Consumer<LibraryProvider>(
      builder: (context, library, _) {
        final filterCount = library.activeFilterCount;
        return Board(
          title: 'Bibliothèque',
          caption: 'Trouvez un quiz par sujet, niveau ou popularité.',
          onRefresh: library.refresh,
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RefreshActionButton(
                isRefreshing: library.isRefreshing,
                onPressed: library.refresh,
              ),
              if (isAuthenticated)
                OutlinedButton.icon(
                  onPressed: () => _openShareCodeSheet(library),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(LucideIcons.key, size: 16),
                  label: const Text('Saisir un code'),
                ),
            ],
          ),
          children: [
            if (library.sharedCode != null) ...[
              const Panel(
                color: AppColors.tealSoft,
                borderColor: AppColors.tealBorder,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(LucideIcons.link, color: AppColors.tealDark),
                  title: Text(
                    'Quiz partagé',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('Consultez les règles avant de commencer.'),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => library.clearSharedCode(),
                  icon: const Icon(LucideIcons.arrowLeft, size: 16),
                  label: const Text('Tous les quiz'),
                ),
              ),
              const SizedBox(height: 6),
            ] else ...[
              _buildSearchRow(context, library, filterCount),
              const SizedBox(height: 10),
              _buildQuickFilterStrip(library),
              const SizedBox(height: 8),
            ],
            StateSection(
              isLoading: library.isLoading,
              error: library.error,
              onRetry: library.load,
              children: () => [
                if (library.quizzes.isEmpty)
                  EmptyState(
                    'Aucun quiz ne correspond à votre recherche.',
                    icon: LucideIcons.search,
                    action: library.hasActiveFilters
                        ? OutlinedButton.icon(
                            onPressed: () {
                              _search.clear();
                              library.resetFilters();
                            },
                            icon: const Icon(LucideIcons.rotateCcw, size: 16),
                            label: const Text('Réinitialiser les filtres'),
                          )
                        : null,
                  ),
                if (library.quizzes.isNotEmpty && library.sharedCode == null)
                  SectionHeading(
                    'Quiz disponibles (${library.quizzes.length})',
                    icon: LucideIcons.bookOpen,
                  ),
                AdaptiveTiles(
                  minWidth: 260,
                  maxColumns: 3,
                  children: [
                    for (final quiz in library.quizzes)
                      QuizCard(quiz: quiz, onStart: () => _startQuiz(quiz)),
                  ],
                ),
                if (library.sharedCode == null &&
                    (library.page > 0 ||
                        library.quizzes.length == ApiConstants.libraryPageSize))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Page précédente',
                          onPressed: library.page == 0
                              ? null
                              : () => library.goToPage(library.page - 1),
                          icon: const Icon(LucideIcons.chevronLeft, size: 20),
                        ),
                        Text(
                          'Page ${library.page + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        IconButton(
                          tooltip: 'Page suivante',
                          onPressed:
                              library.quizzes.length <
                                  ApiConstants.libraryPageSize
                              ? null
                              : () => library.goToPage(library.page + 1),
                          icon: const Icon(LucideIcons.chevronRight, size: 20),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchRow(
    BuildContext context,
    LibraryProvider library,
    int filterCount,
  ) {
    final wide = MediaQuery.sizeOf(context).width >= 680;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (value) => library.searchQuery(value),
            decoration: InputDecoration(
              hintText: 'Rechercher un quiz ou un sujet…',
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: const Icon(
                LucideIcons.search,
                size: 18,
                color: AppColors.slateMuted,
              ),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer',
                      onPressed: () {
                        _search.clear();
                        setState(() {});
                        library.searchQuery('');
                      },
                      icon: const Icon(LucideIcons.x, size: 17),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                borderSide: const BorderSide(color: AppColors.teal, width: 1.8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        if (wide) ...[
          FilledButton(
            onPressed: () => library.searchQuery(_search.text),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
            ),
            child: const Text('Rechercher'),
          ),
          const SizedBox(width: 8),
        ],
        _FilterTriggerButton(
          activeCount: filterCount,
          onTap: () => _openFilterSheet(library),
        ),
      ],
    );
  }

  Widget _buildQuickFilterStrip(LibraryProvider library) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          FilterChip(
            label: const Text('Populaires'),
            selected: library.popular,
            showCheckmark: false,
            avatar: Icon(
              LucideIcons.sparkles,
              size: 14,
              color: library.popular
                  ? AppColors.tealDark
                  : AppColors.slateMuted,
            ),
            onSelected: library.setPopular,
          ),
          if (library.difficulty case final QuizDifficulty diff) ...[
            const SizedBox(width: 8),
            InputChip(
              label: Text(diff.label),
              selected: true,
              showCheckmark: false,
              deleteIcon: const Icon(LucideIcons.x, size: 14),
              onDeleted: () => library.setDifficulty(null),
            ),
          ],
          if (library.subject.isNotEmpty) ...[
            const SizedBox(width: 8),
            InputChip(
              label: Text(library.subject),
              selected: true,
              showCheckmark: false,
              deleteIcon: const Icon(LucideIcons.x, size: 14),
              onDeleted: library.clearSubject,
            ),
          ],
          if (library.hasActiveFilters) ...[
            const SizedBox(width: 4),
            TextButton(
              onPressed: () {
                _search.clear();
                setState(() {});
                library.resetFilters();
              },
              child: const Text('Réinitialiser'),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterTriggerButton extends StatelessWidget {
  const _FilterTriggerButton({required this.activeCount, required this.onTap});

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = activeCount > 0;
    return Semantics(
      button: true,
      label: active ? 'Filtres ($activeCount actifs)' : 'Filtrer les quiz',
      child: Material(
        color: active ? AppColors.tealSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: active ? AppColors.teal : AppColors.border,
            width: active ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.sliders,
                    size: 18,
                    color: active ? AppColors.tealDark : AppColors.navy,
                  ),
                  if (active) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$activeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterResult {
  const _FilterResult({
    required this.subject,
    required this.difficulty,
    required this.popular,
    this.reset = false,
  });

  final String subject;
  final QuizDifficulty? difficulty;
  final bool popular;
  final bool reset;
}

class _LibraryFilterSheet extends StatefulWidget {
  const _LibraryFilterSheet({
    required this.initialSubject,
    required this.initialDifficulty,
    required this.initialPopular,
  });

  final String initialSubject;
  final QuizDifficulty? initialDifficulty;
  final bool initialPopular;

  @override
  State<_LibraryFilterSheet> createState() => _LibraryFilterSheetState();
}

class _LibraryFilterSheetState extends State<_LibraryFilterSheet> {
  late final _subject = TextEditingController(text: widget.initialSubject);
  late QuizDifficulty? _difficulty = widget.initialDifficulty;
  late bool _popular = widget.initialPopular;

  @override
  void dispose() {
    _subject.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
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
                Expanded(
                  child: Text('Filtrer les quiz', style: textTheme.titleLarge),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                    context,
                    const _FilterResult(
                      subject: '',
                      difficulty: null,
                      popular: false,
                      reset: true,
                    ),
                  ),
                  child: const Text('Réinitialiser'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Sujet', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _subject,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: 'Ex. Mathématiques, Histoire, Sciences…',
                filled: true,
                fillColor: AppColors.canvas,
                prefixIcon: const Icon(
                  LucideIcons.bookOpen,
                  size: 18,
                  color: AppColors.slateMuted,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Difficulté', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: _difficulty == null,
                  onSelected: (_) => setState(() => _difficulty = null),
                ),
                for (final diff in QuizDifficulty.values)
                  ChoiceChip(
                    label: Text(diff.label),
                    selected: _difficulty == diff,
                    onSelected: (_) => setState(() => _difficulty = diff),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Material(
              color: AppColors.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                value: _popular,
                activeThumbColor: AppColors.teal,
                onChanged: (value) => setState(() => _popular = value),
                title: const Text(
                  'Trier par popularité',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Afficher les quiz les plus joués en tête',
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _FilterResult(
                  subject: _subject.text,
                  difficulty: _difficulty,
                  popular: _popular,
                ),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
              ),
              child: const Text('Appliquer les filtres'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareCodeSheet extends StatefulWidget {
  const _ShareCodeSheet();

  @override
  State<_ShareCodeSheet> createState() => _ShareCodeSheetState();
}

class _ShareCodeSheetState extends State<_ShareCodeSheet> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _confirm() {
    final value = _code.text.trim();
    if (value.isNotEmpty) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Ouvrir un quiz partagé', style: textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Saisissez le code transmis par le créateur ou l’enseignant.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _confirm(),
            decoration: InputDecoration(
              labelText: 'Code du quiz',
              filled: true,
              fillColor: AppColors.canvas,
              prefixIcon: const Icon(
                LucideIcons.key,
                size: 18,
                color: AppColors.slateMuted,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _confirm,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
            ),
            child: const Text('Ouvrir le quiz'),
          ),
        ],
      ),
    );
  }
}
