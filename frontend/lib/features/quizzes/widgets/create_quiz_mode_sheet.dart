import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';

enum CreateQuizMode { ai, manual }

Future<CreateQuizMode?> showCreateQuizModeSheet(BuildContext context) {
  return showModalBottomSheet<CreateQuizMode>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 520),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _CreateQuizModeSheet(),
  );
}

class _CreateQuizModeSheet extends StatelessWidget {
  const _CreateQuizModeSheet();

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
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
            const SizedBox(height: 18),
            Text('Nouveau quiz', style: typography.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Choisissez comment vous souhaitez créer votre quiz.',
              style: typography.bodyMedium,
            ),
            const SizedBox(height: 16),
            _ModeOptionCard(
              icon: LucideIcons.sparkles,
              iconColor: AppColors.tealDark,
              iconBackground: AppColors.tealSoft,
              borderColor: AppColors.tealBorder,
              badge: 'Rapide',
              title: 'Générer avec l’IA',
              subtitle: 'Décrivez un sujet, choisissez le nombre et le type de questions.',
              onTap: () => Navigator.of(context).pop(CreateQuizMode.ai),
            ),
            const SizedBox(height: 10),
            _ModeOptionCard(
              icon: LucideIcons.pencil,
              iconColor: AppColors.navy,
              iconBackground: AppColors.surfaceSubtle,
              borderColor: AppColors.border,
              title: 'Créer manuellement',
              subtitle: 'Rédigez vos questions une par une directement dans l’éditeur.',
              onTap: () => Navigator.of(context).pop(CreateQuizMode.manual),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.borderColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final Color borderColor;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: borderColor, width: 1.2),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.navy,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        if (badge != null)
                          Tag(
                            badge!,
                            color: AppColors.tealDark,
                            backgroundColor: AppColors.tealSoft,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.slateMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
