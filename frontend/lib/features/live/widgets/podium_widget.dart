import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';
import '../models/live_models.dart';

class PodiumWidget extends StatelessWidget {
  const PodiumWidget({super.key, required this.rows, this.compact = false});

  final List<LiveLeaderboardEntry> rows;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final order = [
      if (rows.length > 1) rows[1],
      rows.first,
      if (rows.length > 2) rows[2],
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final row in order)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 6),
                  child: _PodiumPlace(row: row, compact: compact),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({required this.row, required this.compact});

  final LiveLeaderboardEntry row;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rank = row.rank;
    final tint = switch (rank) {
      1 => AppColors.gold,
      2 => AppColors.silver,
      _ => AppColors.bronze,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rank == 1 && !compact)
          Icon(LucideIcons.trophy, color: tint, size: 28),
        const SizedBox(height: 4),
        AvatarBadge(row.name, color: tint, size: compact ? 36 : 52),
        const SizedBox(height: 6),
        Text(
          row.name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w700,
            fontSize: compact ? 12 : 14.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${row.score} pts',
          style: TextStyle(
            color: tint,
            fontWeight: FontWeight.w700,
            fontSize: compact ? 12 : 13.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height:
              (compact ? 26.0 : 44.0) +
              (rank == 1
                  ? 20
                  : rank == 2
                  ? 10
                  : 0),
          constraints: const BoxConstraints(maxWidth: 148),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.14),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(10),
              bottom: Radius.circular(4),
            ),
            border: Border.all(color: tint.withValues(alpha: 0.45)),
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              color: tint,
              fontWeight: FontWeight.w900,
              fontSize: compact ? 16 : 22,
            ),
          ),
        ),
      ],
    );
  }
}
