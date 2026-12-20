import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_layout.dart';

class RefreshActionButton extends StatelessWidget {
  const RefreshActionButton({
    super.key,
    required this.onPressed,
    this.isRefreshing = false,
    this.tooltip = 'Actualiser',
  });

  final VoidCallback? onPressed;
  final bool isRefreshing;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 42,
        height: 42,
        child: OutlinedButton(
          onPressed: isRefreshing ? null : onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.navy,
            side: const BorderSide(color: AppColors.border),
            padding: EdgeInsets.zero,
            minimumSize: const Size(42, 42),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: isRefreshing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.teal,
                  ),
                )
              : const Icon(LucideIcons.refreshCw, size: 17),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(
    this.text, {
    super.key,
    this.icon,
    this.color = AppColors.tealDark,
    this.backgroundColor,
  });

  final String text;
  final IconData? icon;
  final Color color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: backgroundColor ?? color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ),
      ],
    ),
  );
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge(
    this.name, {
    super.key,
    this.size = 36,
    this.color = AppColors.tealDark,
  });

  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final initials = words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        initials.isEmpty ? 'Q' : initials,
        style: TextStyle(
          color: color,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile(
    this.label,
    this.value,
    this.icon, {
    super.key,
    this.color = AppColors.tealDark,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final badge = Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
        if (constraints.maxWidth < 140) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [badge, const SizedBox(height: 8), details],
          );
        }
        return Row(
          children: [
            badge,
            const SizedBox(width: 12),
            Expanded(child: details),
          ],
        );
      },
    ),
  );
}

class QuizArtwork extends StatelessWidget {
  const QuizArtwork(
    this.subject, {
    super.key,
    this.height = 104,
    this.title = '',
    this.radius = 12,
  });

  final String subject;
  final String title;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final category = subject.toLowerCase();
    final topics = '$category ${title.toLowerCase()}';
    final artwork = switch (topics) {
      final topic
          when RegExp(r'foot|sport|basket|rugby|tennis').hasMatch(topic) =>
        'sport',
      final topic when RegExp(r'math|algèbre|géométr|calcul').hasMatch(topic) =>
        'mathematics',
      final topic
          when RegExp(r'scien|biolog|phys|chim|santé').hasMatch(topic) =>
        'science',
      final topic
          when RegExp(r'informat|code|programm|numérique').hasMatch(topic) =>
        'computing',
      final topic
          when RegExp(r'lang|français|anglais|espagnol|littér')
              .hasMatch(topic) =>
        'languages',
      final topic when topic.contains('maroc') => 'morocco',
      final topic
          when RegExp(r'g[ée]ograph|capitale|cartograph').hasMatch(topic) =>
        'geography',
      final topic when RegExp(r'hist|civilisation|antiqu').hasMatch(topic) =>
        'history',
      _ => 'general',
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/categories/$artwork.jpg',
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
  }
}

class ClockRing extends StatelessWidget {
  const ClockRing({
    super.key,
    required this.time,
    required this.fraction,
    this.size = 64,
  });

  final String time;
  final double fraction;
  final double size;

  @override
  Widget build(BuildContext context) {
    final low = fraction < 0.2;
    return Semantics(
      label: 'Temps restant $time',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CircularProgressIndicator(
                value: fraction.clamp(0, 1),
                strokeWidth: 4,
                strokeCap: StrokeCap.round,
                color: low ? AppColors.warning : AppColors.teal,
                backgroundColor: AppColors.border,
              ),
            ),
            Text(
              time,
              style: TextStyle(
                color: low ? AppColors.warning : AppColors.navy,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.index,
    required this.text,
    required this.selected,
    this.prominent = false,
    this.onTap,
  });

  final int index;
  final String text;
  final bool selected;
  final bool prominent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      selected: selected,
      button: true,
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: prominent ? 16 : 14,
              vertical: prominent ? 15 : 13,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.tealSoft : AppColors.surface,
              border: Border.all(
                color: selected ? AppColors.teal : AppColors.borderStrong,
                width: selected ? 1.6 : 1,
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.teal : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    String.fromCharCode(65 + index),
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? LucideIcons.circleCheck : LucideIcons.circle,
                  color: selected ? AppColors.teal : AppColors.borderStrong,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class PromptDialog extends StatefulWidget {
  const PromptDialog({
    super.key,
    required this.title,
    required this.field,
    this.initial,
  });

  final String title;
  final String field;
  final String? initial;

  @override
  State<PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<PromptDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      autofocus: true,
      decoration: InputDecoration(labelText: widget.field),
      controller: _controller,
      onSubmitted: (_) => _confirm(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: _confirm, child: const Text('Valider')),
    ],
  );
}

Future<String?> showPromptDialog(
  BuildContext context,
  String title,
  String field, {
  String? initial,
}) => showDialog<String>(
  context: context,
  builder: (_) => PromptDialog(title: title, field: field, initial: initial),
);

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
