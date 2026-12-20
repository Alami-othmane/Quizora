import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/live_models.dart';
import '../providers/live_provider.dart';
import '../repositories/live_repository.dart';
import '../services/live_socket_service.dart';
import '../services/live_sound_service.dart';
import '../widgets/podium_widget.dart';
import '../widgets/room_banner.dart';

class LiveRoomScreen extends StatelessWidget {
  const LiveRoomScreen({
    super.key,
    required this.initial,
    this.profileOverride,
    this.demonstration = false,
    this.soundService,
  });

  final LiveRoom initial;
  final UserProfile? profileOverride;
  final bool demonstration;
  final LiveSoundService? soundService;

  @override
  Widget build(BuildContext context) {
    final profile =
        profileOverride ??
        context.read<AuthProvider>().profile ??
        const UserProfile(id: '');

    return ChangeNotifierProvider(
      create: (context) => LiveRoomSessionProvider(
        repository: context.read<LiveRepository>(),
        socketService: LiveSocketService(context.read<ApiClient>()),
        initial: initial,
        currentUserId: profile.id,
        demonstration: demonstration,
        soundService: soundService,
      ),
      child: _LiveRoomBody(profile: profile, demonstration: demonstration),
    );
  }
}

class _LiveRoomBody extends StatefulWidget {
  const _LiveRoomBody({required this.profile, required this.demonstration});

  final UserProfile profile;
  final bool demonstration;

  @override
  State<_LiveRoomBody> createState() => _LiveRoomBodyState();
}

class _LiveRoomBodyState extends State<_LiveRoomBody>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<LiveRoomSessionProvider>().resyncOnResume();
    }
  }

  Future<void> _copyCode(BuildContext context, String code) =>
      runAction(context, () async {
        await Clipboard.setData(ClipboardData(text: code));
        if (context.mounted) showNotice(context, 'Code copié.');
      });

  Future<void> _refresh(
    BuildContext context,
    LiveRoomSessionProvider session,
  ) => runAction(context, session.refreshRoom);

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final demonstration = widget.demonstration;
    return Consumer<LiveRoomSessionProvider>(
      builder: (context, session, _) {
        final room = session.room;
        final state = room.state;
        final rows = room.leaderboard;
        final question = room.question;
        final active = state == LiveRoomState.active;
        final provisional = active || state == LiveRoomState.reveal;
        final rankCounts = <int, int>{};
        for (final row in rows) {
          rankCounts.update(row.rank, (count) => count + 1, ifAbsent: () => 1);
        }
        final hasPoints = rows.any((row) => row.score > 0);
        final scoredLeaders = rows
            .where((row) => row.score > 0)
            .take(3)
            .toList();
        final showPodium =
            scoredLeaders.isNotEmpty &&
            scoredLeaders.every((row) => rankCounts[row.rank] == 1);
        final provisionalLeaders =
            provisional &&
                showPodium &&
                rows.every((row) => row.score > 0) &&
                rankCounts.length == rows.length
            ? scoredLeaders
            : const <LiveLeaderboardEntry>[];
        final me = rows
            .where((row) => row.participantId == profile.id)
            .firstOrNull;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Compétition en direct'),
            shape: const Border(bottom: BorderSide(color: AppColors.border)),
            actions: [
              if (!demonstration) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: _SoundToggleButton(
                      isMuted: session.isMuted,
                      onPressed: session.toggleMute,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: RefreshActionButton(
                      isRefreshing: session.isRefreshing,
                      onPressed: () => _refresh(context, session),
                    ),
                  ),
                ),
              ],
            ],
          ),
          body: Board(
            title: '',
            onRefresh: demonstration ? null : () => _refresh(context, session),
            children: [
              RoomBanner(
                title: room.title,
                status: demonstration
                    ? 'Données de démonstration'
                    : active
                    ? 'En direct'
                    : state.label,
                details: '${rows.length} participant(s)',
                statusColor: active ? AppColors.tealBorder : Colors.white,
                action: OutlinedButton.icon(
                  onPressed: demonstration
                      ? null
                      : () => _copyCode(context, room.code),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF475C7F)),
                  ),
                  icon: const Icon(LucideIcons.copy, size: 16),
                  label: Text('Code ${room.code}'),
                ),
              ),
              if (demonstration)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Aperçu hors ligne. Résultats simulés.'),
                )
              else if (profile.isDemoAccount)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Tag('Compte de démonstration'),
                  ),
                ),
              if (!demonstration && !session.isClosed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: _connectionTag(session.connectionStatus),
                      ),
                      if (session.connectionStatus ==
                          RoomConnectionStatus.reconnecting)
                        TextButton.icon(
                          onPressed: session.isRefreshing
                              ? null
                              : () => _refresh(context, session),
                          icon: const Icon(LucideIcons.refreshCw, size: 15),
                          label: const Text('Actualiser'),
                        ),
                    ],
                  ),
                ),
              SplitPanels(
                breakpoint: 840,
                main: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state == LiveRoomState.finished) ...[
                      if (showPodium)
                        _resultPodium(scoredLeaders)
                      else if (rows.isEmpty)
                        const EmptyState(
                          'Aucun classement pour cette compétition.',
                        )
                      else
                        Panel(
                          child: Text(
                            hasPoints
                                ? 'Le classement final indique les places partagées.'
                                : 'Aucun point marqué pendant cette compétition.',
                          ),
                        ),
                      if (me != null)
                        MetricTile(
                          'Votre résultat final${hasPoints ? ' · ${_rankLabel(me, rankCounts)}' : ''}',
                          '${me.score} pts',
                          LucideIcons.star,
                          color: AppColors.gold,
                        ),
                    ],
                    if (state == LiveRoomState.lobby) _lobby(session.isHost),
                    if (question != null)
                      _questionPanel(context, session, question, me),
                    if (state == LiveRoomState.reveal)
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeading(
                              'Manche terminée',
                              icon: LucideIcons.chartColumn,
                            ),
                            Text(
                              me?.lastPoints == null
                                  ? 'Les résultats de cette question sont disponibles.'
                                  : '+${me!.lastPoints} points sur cette question.',
                            ),
                          ],
                        ),
                      ),
                    if (state == LiveRoomState.cancelled)
                      const EmptyState('Cette compétition a été annulée.'),
                    if (session.isHost && !session.isClosed && !demonstration)
                      _hostControls(context, session, rows),
                  ],
                ),
                side: _standings(
                  state: state,
                  rows: rows,
                  rankCounts: rankCounts,
                  provisionalLeaders: provisionalLeaders,
                  hasPoints: hasPoints,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _connectionTag(RoomConnectionStatus status) {
    final (color, bg, icon) = switch (status) {
      RoomConnectionStatus.synchronized => (
        AppColors.success,
        AppColors.successSoft,
        LucideIcons.radio,
      ),
      RoomConnectionStatus.connecting => (
        AppColors.tealDark,
        AppColors.tealSoft,
        LucideIcons.refreshCw,
      ),
      RoomConnectionStatus.reconnecting => (
        AppColors.warning,
        AppColors.warningSoft,
        LucideIcons.wifiOff,
      ),
      RoomConnectionStatus.denied => (
        AppColors.danger,
        AppColors.dangerSoft,
        LucideIcons.ban,
      ),
    };
    return Tag(status.label, icon: icon, color: color, backgroundColor: bg);
  }

  Widget _lobby(bool isHost) => Panel(
    color: AppColors.tealSoft,
    borderColor: AppColors.tealBorder,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading('Salon d’attente', icon: LucideIcons.radio),
        Text(
          isHost
              ? 'Partagez le code puis démarrez quand les joueurs sont prêts.'
              : 'La compétition commencera lorsque l’hôte la lancera.',
          style: const TextStyle(color: AppColors.navy),
        ),
      ],
    ),
  );

  Widget _hostControls(
    BuildContext context,
    LiveRoomSessionProvider session,
    List<LiveLeaderboardEntry> rows,
  ) {
    final room = session.room;
    final state = room.state;
    final canAdvanceState =
        state == LiveRoomState.lobby ||
        state == LiveRoomState.active ||
        state == LiveRoomState.reveal;
    final isLastQuestion =
        room.totalQuestions != null &&
        room.totalQuestions! > 0 &&
        (room.questionIndex ?? 0) + 1 >= room.totalQuestions!;
    final disableAdvance =
        session.isBusy || (state == LiveRoomState.lobby && rows.isEmpty);

    final (advanceIcon, advanceLabel) = switch (state) {
      LiveRoomState.lobby => (LucideIcons.play, 'Démarrer'),
      LiveRoomState.active || LiveRoomState.reveal when isLastQuestion => (
        LucideIcons.trophy,
        'Afficher les résultats finaux',
      ),
      _ => (LucideIcons.skipForward, 'Question suivante'),
    };

    return Panel(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final primary = FilledButton.icon(
            icon: Icon(advanceIcon, size: 17),
            onPressed: disableAdvance
                ? null
                : () => runAction(context, session.advanceRoom),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(advanceLabel, maxLines: 1),
            ),
          );
          final cancel = OutlinedButton.icon(
            icon: const Icon(LucideIcons.x, size: 16),
            onPressed: session.isBusy
                ? null
                : () => runAction(context, session.cancelRoom),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Annuler le salon', maxLines: 1),
            ),
          );

          if (constraints.maxWidth < 420) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canAdvanceState) ...[
                  SizedBox(height: 48, child: primary),
                  const SizedBox(height: 10),
                ],
                SizedBox(height: 46, child: cancel),
              ],
            );
          }

          return Row(
            children: [
              if (canAdvanceState) ...[
                Expanded(child: SizedBox(height: 48, child: primary)),
                const SizedBox(width: 10),
              ],
              SizedBox(height: 48, child: cancel),
            ],
          );
        },
      ),
    );
  }

  Widget _standings({
    required LiveRoomState state,
    required List<LiveLeaderboardEntry> rows,
    required Map<int, int> rankCounts,
    required List<LiveLeaderboardEntry> provisionalLeaders,
    required bool hasPoints,
  }) {
    final profile = widget.profile;
    final provisional =
        state == LiveRoomState.active || state == LiveRoomState.reveal;
    final ranked = provisional || state == LiveRoomState.finished;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(switch (state) {
            LiveRoomState.lobby => 'Participants',
            LiveRoomState.active ||
            LiveRoomState.reveal => 'Classement provisoire',
            LiveRoomState.cancelled => 'Participants',
            LiveRoomState.finished => 'Classement final',
          }, icon: LucideIcons.barChart),
          if (rows.isEmpty)
            Text(switch (state) {
              LiveRoomState.lobby => 'Le salon attend ses participants.',
              LiveRoomState.cancelled => 'Aucun participant dans ce salon.',
              _ => 'Aucun participant classé.',
            }),
          if (rows.isNotEmpty && !hasPoints && provisional)
            const Text('Aucun point marqué.'),
          if (provisionalLeaders.isNotEmpty) ...[
            PodiumWidget(rows: provisionalLeaders, compact: true),
            const SizedBox(height: 10),
          ],
          for (final row in rows.skip(provisionalLeaders.length))
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              selected: row.participantId == profile.id,
              selectedTileColor: AppColors.tealSoft,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              leading: AvatarBadge(
                row.name,
                size: 32,
                color:
                    state == LiveRoomState.finished &&
                        hasPoints &&
                        row.rank == 1 &&
                        rankCounts[1] == 1
                    ? AppColors.gold
                    : AppColors.tealDark,
              ),
              title: Text(
                row.participantId == profile.id
                    ? '${row.name} (vous)'
                    : row.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: ranked && hasPoints
                  ? Text(
                      [
                        _rankLabel(row, rankCounts),
                        if ((row.lastPoints ?? 0) > 0) '+${row.lastPoints} pts',
                      ].join(' · '),
                    )
                  : null,
              trailing: ranked
                  ? Text(
                      '${row.score} pts',
                      style: const TextStyle(
                        color: AppColors.tealDark,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  String _rankLabel(LiveLeaderboardEntry row, Map<int, int> rankCounts) =>
      'Rang ${row.rank}${(rankCounts[row.rank] ?? 0) > 1 ? ' ex æquo' : ''}';

  Widget _resultPodium(List<LiveLeaderboardEntry> rows) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Podium', icon: LucideIcons.trophy),
        const SizedBox(height: 4),
        PodiumWidget(rows: rows.take(3).toList()),
      ],
    ),
  );

  Widget _questionPanel(
    BuildContext context,
    LiveRoomSessionProvider session,
    LiveQuestion question,
    LiveLeaderboardEntry? me,
  ) {
    final demonstration = widget.demonstration;
    final room = session.room;
    final current = (room.questionIndex ?? 0) + 1;
    final total = room.totalQuestions ?? 0;
    final progress = total > 0 ? current / total : 0.0;
    final seconds = session.remainingSeconds;
    final duration = session.questionDurationSeconds;

    return Panel(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            'Question $current sur $total',
            icon: LucideIcons.zap,
            action: me == null
                ? null
                : Tag(
                    '${me.score} pts',
                    icon: LucideIcons.star,
                    color: AppColors.gold,
                    backgroundColor: AppColors.warningSoft,
                  ),
          ),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: progress, minHeight: 7),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(progress * 100).round()} %',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  question.prompt,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 14),
              ClockRing(
                time: '$seconds s',
                fraction: duration <= 0 ? 0 : seconds / duration,
                size: 70,
              ),
            ],
          ),
          const SizedBox(height: 20),
          AdaptiveTiles(
            maxColumns: 2,
            minWidth: 260,
            children: [
              for (final (index, value) in question.choices.indexed)
                AnswerOption(
                  index: index,
                  selected: session.selectedChoices.contains(index),
                  text: value,
                  prominent: true,
                  onTap:
                      demonstration ||
                          session.isHost ||
                          session.answered ||
                          session.isBusy ||
                          seconds == 0
                      ? null
                      : () => session.toggleChoice(index),
                ),
            ],
          ),
          if (!session.isHost && !demonstration) ...[
            const Divider(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed:
                    session.answered ||
                        session.isBusy ||
                        session.selectedChoices.isEmpty ||
                        seconds == 0
                    ? null
                    : () => runAction(context, session.submitAnswer),
                icon: Icon(
                  session.answered ? LucideIcons.circleCheck : LucideIcons.send,
                  size: 17,
                ),
                label: Text(
                  session.answered
                      ? 'Réponse enregistrée'
                      : 'Envoyer ma réponse',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SoundToggleButton extends StatelessWidget {
  const _SoundToggleButton({required this.isMuted, required this.onPressed});

  final bool isMuted;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isMuted ? 'Activer le son' : 'Couper le son',
      child: SizedBox(
        width: 42,
        height: 42,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: isMuted
                ? AppColors.surfaceSubtle
                : AppColors.surface,
            foregroundColor: isMuted ? AppColors.slateMuted : AppColors.navy,
            side: const BorderSide(color: AppColors.border),
            padding: EdgeInsets.zero,
            minimumSize: const Size(42, 42),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Icon(
            isMuted ? LucideIcons.volumeX : LucideIcons.volume2,
            size: 17,
          ),
        ),
      ),
    );
  }
}
