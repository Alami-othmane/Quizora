import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_layout.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Chargement',
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _skeletonLine(widthFactor: 0.45, height: 14),
          const SizedBox(height: 10),
          _skeletonCard(),
          const SizedBox(height: 10),
          _skeletonCard(),
        ],
      ),
    ),
  );

  Widget _skeletonLine({required double widthFactor, required double height}) =>
      FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: widthFactor,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      );

  Widget _skeletonCard() => Container(
    height: 68,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _skeletonLine(widthFactor: 0.58, height: 12),
        const SizedBox(height: 8),
        _skeletonLine(widthFactor: 0.34, height: 10),
      ],
    ),
  );
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Panel(
    color: AppColors.dangerSoft,
    borderColor: AppColors.danger.withValues(alpha: 0.25),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(LucideIcons.circleAlert, color: AppColors.danger, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(message, style: const TextStyle(color: AppColors.navy)),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.message, {
    super.key,
    this.icon = LucideIcons.inbox,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Panel(
    color: AppColors.surfaceSubtle,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: Column(
      children: [
        Icon(icon, size: 28, color: AppColors.slateMuted),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

class StateSection extends StatelessWidget {
  const StateSection({
    super.key,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.children,
  });

  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final List<Widget> Function() children;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const LoadingView();
    if (error != null) {
      return ErrorStateView(message: error!, onRetry: onRetry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children(),
    );
  }
}
