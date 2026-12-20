import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'quizora_logo.dart';

class Board extends StatelessWidget {
  const Board({
    super.key,
    required this.title,
    required this.children,
    this.caption,
    this.trailing,
    this.onRefresh,
    this.maxWidth = 1160,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  });

  final String title;
  final String? caption;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final List<Widget> children;
  final double maxWidth;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    final horizontal = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 28.0;
    final list = ListView(
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      keyboardDismissBehavior: keyboardDismissBehavior,
      padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 40),
      children: [
        if (title.isNotEmpty) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.md,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.headlineMedium),
                  if (caption != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(caption!, style: typography.bodyLarge),
                  ],
                ],
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        ...children,
      ],
    );
    final content = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: list,
      ),
    );
    return ColoredBox(
      color: AppColors.canvas,
      child: onRefresh == null
          ? content
          : RefreshIndicator(
              color: AppColors.teal,
              backgroundColor: AppColors.surface,
              onRefresh: onRefresh!,
              child: content,
            ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(18),
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  final Widget child;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Material(
      color: color ?? AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: borderColor ?? AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.icon, this.action});

  final String title;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 10),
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
              Icon(icon, size: 19, color: AppColors.tealDark),
              const SizedBox(width: 8),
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

class AdaptiveTiles extends StatelessWidget {
  const AdaptiveTiles({
    super.key,
    required this.children,
    this.maxColumns = 3,
    this.minWidth = 220,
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
    this.breakpoint = 860,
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
          children: [main, const SizedBox(height: 12), side],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 7, child: main),
          const SizedBox(width: 24),
          Expanded(flex: 4, child: side),
        ],
      );
    },
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.light = false});

  final bool light;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const QuizoraLogoMark(size: 34),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'Quizora',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: light ? Colors.white : AppColors.navy,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
      ),
    ],
  );
}
