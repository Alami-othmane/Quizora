import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/live_models.dart';
import '../providers/live_provider.dart';
import '../widgets/room_banner.dart';

class LiveRoomsScreen extends StatefulWidget {
  const LiveRoomsScreen({super.key});

  @override
  State<LiveRoomsScreen> createState() => _LiveRoomsScreenState();
}

class _LiveRoomsScreenState extends State<LiveRoomsScreen> {
  bool _joining = false;
  String? _openingRoomId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LiveRoomsProvider>().load();
    });
  }

  Future<void> _openRoom(
    Future<LiveRoom> Function() load, {
    bool joiningByCode = false,
    String? roomId,
  }) async {
    if (_joining || _openingRoomId != null) return;
    setState(() {
      if (joiningByCode) {
        _joining = true;
      } else {
        _openingRoomId = roomId;
      }
    });
    try {
      await runAction(context, () async {
        final room = await load();
        if (!mounted) return;
        setState(() {
          _joining = false;
          _openingRoomId = null;
        });
        await context.pushNamed(
          AppRoutes.liveRoom,
          extra: LiveRoomRouteArgs(initial: room),
        );
        if (mounted) {
          try {
            context.read<DashboardProvider>().invalidate();
          } on ProviderNotFoundException {
            // Optional provider in isolated tests.
          }
          await context.read<LiveRoomsProvider>().load();
        }
      });
    } finally {
      if (mounted && (_joining || _openingRoomId != null)) {
        setState(() {
          _joining = false;
          _openingRoomId = null;
        });
      }
    }
  }

  Future<void> _joinRoom() async {
    if (_joining || _openingRoomId != null) return;
    final code = await showPromptDialog(
      context,
      'Rejoindre une compétition',
      'Code du salon',
    );
    if (mounted && code != null) {
      final cleaned = code.trim();
      if (cleaned.isEmpty) return;
      await _openRoom(
        () => context.read<LiveRoomsProvider>().joinRoom(cleaned),
        joiningByCode: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canHost = context.select<AuthProvider, bool>((a) => a.canAuthor);

    final isOpeningAny = _joining || _openingRoomId != null;

    return Consumer<LiveRoomsProvider>(
      builder: (context, liveRooms, _) => Column(
        children: [
          if (isOpeningAny) const LinearProgressIndicator(minHeight: 2.5),
          Expanded(
            child: Board(
              title: 'Compétitions en direct',
              onRefresh: liveRooms.load,
              trailing: RefreshActionButton(
                isRefreshing: liveRooms.isRefreshing,
                onPressed: liveRooms.load,
              ),
              children: [
                RoomBanner(
                  title: 'Rejoindre une compétition',
                  status: 'Salons Quizora',
                  details: canHost
                      ? 'Rejoignez un salon par son code, ou ouvrez-en un depuis un quiz publié dans le Studio.'
                      : 'Saisissez le code partagé par l’hôte pour entrer dans son salon.',
                  action: FilledButton.icon(
                    onPressed: isOpeningAny ? null : _joinRoom,
                    icon: _joining
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.slateMuted,
                            ),
                          )
                        : const Icon(LucideIcons.zap, size: 17),
                    label: Text(
                      _joining ? 'Connexion au salon…' : 'Rejoindre un salon',
                    ),
                  ),
                ),
                const SectionHeading('Mes salons', icon: LucideIcons.radio),
                StateSection(
                  isLoading: liveRooms.isLoading,
                  error: liveRooms.error,
                  onRetry: liveRooms.load,
                  children: () => [
                    if (liveRooms.rooms.isEmpty)
                      const EmptyState(
                        'Aucun salon dans votre historique.',
                        icon: LucideIcons.zap,
                      )
                    else
                      Panel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final (i, room)
                                in liveRooms.rooms.indexed) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                enabled: !isOpeningAny,
                                leading: Icon(
                                  LucideIcons.radio,
                                  size: 19,
                                  color: room.state == LiveRoomState.active
                                      ? AppColors.teal
                                      : AppColors.slateMuted,
                                ),
                                title: Text(
                                  room.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(room.state.label),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _stateTag(room.state),
                                    const SizedBox(width: 6),
                                    if (_openingRoomId == room.id)
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.teal,
                                        ),
                                      )
                                    else
                                      const Icon(
                                        LucideIcons.chevronRight,
                                        size: 18,
                                      ),
                                  ],
                                ),
                                onTap: () => _openRoom(
                                  () => liveRooms.fetchRoom(room.id),
                                  roomId: room.id,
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
          ),
        ],
      ),
    );
  }

  Widget _stateTag(LiveRoomState state) => switch (state) {
    LiveRoomState.active => Tag(
      state.label,
      color: AppColors.tealDark,
      backgroundColor: AppColors.tealSoft,
    ),
    LiveRoomState.finished => Tag(
      state.label,
      color: AppColors.success,
      backgroundColor: AppColors.successSoft,
    ),
    LiveRoomState.cancelled => Tag(
      state.label,
      color: AppColors.danger,
      backgroundColor: AppColors.dangerSoft,
    ),
    LiveRoomState.lobby || LiveRoomState.reveal => Tag(
      state.label,
      color: AppColors.slate,
      backgroundColor: AppColors.surfaceSubtle,
    ),
  };
}
