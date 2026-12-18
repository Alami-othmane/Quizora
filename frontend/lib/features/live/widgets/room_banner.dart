import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';

class RoomBanner extends StatelessWidget {
  const RoomBanner({
    super.key,
    required this.title,
    required this.status,
    required this.details,
    required this.action,
    this.statusColor = AppColors.tealBorder,
  });

  final String title;
  final String status;
  final String details;
  final Widget action;
  final Color statusColor;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 14,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tag(
                status,
                icon: LucideIcons.zap,
                color: statusColor,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                details,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.navyMuted),
              ),
            ],
          ),
        ),
        action,
      ],
    ),
  );
}
