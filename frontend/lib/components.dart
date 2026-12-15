import 'package:flutter/material.dart';

import 'api.dart';
import 'ui.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.icon, this.action});
  final String title;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 13),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: lavender),
              const SizedBox(width: 9),
            ],
            Flexible(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ],
        ),
        ?action,
      ],
    ),
  );
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.icon, this.color = lavender});
  final String text;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      border: Border.all(color: color.withValues(alpha: .22)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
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
    this.size = 38,
    this.color = lavender,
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
        gradient: LinearGradient(
          colors: [color.withValues(alpha: .32), color.withValues(alpha: .12)],
        ),
        border: Border.all(color: color.withValues(alpha: .45)),
      ),
      child: Text(
        initials.isEmpty ? 'Q' : initials,
        style: TextStyle(
          color: color,
          fontSize: size * .32,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class AdaptiveTiles extends StatelessWidget {
  const AdaptiveTiles({
    super.key,
    required this.children,
    this.maxColumns = 3,
    this.minWidth = 218,
  });
  final List<Widget> children;
  final int maxColumns;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      const gap = 14.0;
      final columns = ((size.maxWidth + gap) / (minWidth + gap)).floor().clamp(
        1,
        maxColumns,
      );
      final width = (size.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: 0,
        children: [
          for (final item in children) SizedBox(width: width, child: item),
        ],
      );
    },
  );
}

class SplitPanels extends StatelessWidget {
  const SplitPanels({
    super.key,
    required this.main,
    required this.side,
    this.breakpoint = 850,
  });
  final Widget main;
  final Widget side;
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      if (size.maxWidth < breakpoint) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [main, const SizedBox(height: 10), side],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 7, child: main),
          const SizedBox(width: 20),
          Expanded(flex: 3, child: side),
        ],
      );
    },
  );
}

class MetricTile extends StatelessWidget {
  const MetricTile(
    this.label,
    this.value,
    this.icon, {
    super.key,
    this.color = lavender,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Panel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final badge = Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 22),
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800, color: ink),
            ),
            Text(label),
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
    this.height = 102,
    this.title = '',
    this.radius = 13,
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
      'compétition ' => null,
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
        artwork == null
            ? 'assets/quizora-trophy.png'
            : 'assets/categories/$artwork.jpg',
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
  }
}

class QuizCard extends StatelessWidget {
  const QuizCard({
    super.key,
    required this.quiz,
    required this.onStart,
    this.compact = false,
  });

  final Json quiz;
  final VoidCallback onStart;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final subject = quiz['subject'] as String;
    final title = quiz['title'] as String;
    final narrow = MediaQuery.sizeOf(context).width <= 600;
    final difficulty = switch (quiz['difficulty']) {
      'HARD' => const Color(0xffff9caa),
      'MEDIUM' => gold,
      _ => mint,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: surfaceRaised,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xff4b4277)),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QuizArtwork(
              subject,
              title: title,
              height: compact ? 109 : 156,
              radius: 0,
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 11 : 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      Tag(subject),
                      Tag(label(quiz['difficulty']), color: difficulty),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    title,
                    maxLines: narrow ? null : 2,
                    overflow: narrow
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: ink, fontWeight: FontWeight.w800),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 5),
                    Text(
                      quiz['description'] as String,
                      maxLines: narrow ? null : 2,
                      overflow: narrow
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 5,
                    children: [
                      _QuizFact(
                        Icons.quiz_outlined,
                        "${quiz['questionCount']} questions",
                      ),
                      _QuizFact(Icons.schedule, "${quiz['durationSeconds']} s"),
                      if (!compact)
                        _QuizFact(
                          Icons.replay,
                          "${quiz['maxAttempts']} tentative(s)",
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: onStart,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Commencer'),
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

class _QuizFact extends StatelessWidget {
  const _QuizFact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: lavender),
      const SizedBox(width: 4),
      Text(text, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class ClockRing extends StatelessWidget {
  const ClockRing({
    super.key,
    required this.time,
    required this.fraction,
    this.size = 68,
  });
  final String time;
  final double fraction;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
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
              color: fraction < .2 ? gold : lavender,
              backgroundColor: border,
            ),
          ),
          Text(
            time,
            style: const TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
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
    padding: const EdgeInsets.only(bottom: 9),
    child: Semantics(
      selected: selected,
      button: true,
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Ink(
            padding: EdgeInsets.all(prominent ? 15 : 11),
            decoration: BoxDecoration(
              color: selected
                  ? accentSurface
                  : prominent
                  ? surfaceRaised
                  : navy,
              gradient: selected && prominent
                  ? const LinearGradient(
                      colors: [Color(0xff6540b2), Color(0xff432782)],
                    )
                  : null,
              boxShadow: selected && prominent
                  ? [
                      BoxShadow(
                        color: violet.withValues(alpha: .27),
                        blurRadius: 14,
                      ),
                    ]
                  : null,
              border: Border.all(color: selected ? lavender : border),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Tag(String.fromCharCode(65 + index)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(color: ink, fontSize: 15),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  color: selected ? lavender : muted,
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
