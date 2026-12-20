import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../models/group_models.dart';
import '../providers/groups_provider.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GroupsProvider>().load();
    });
  }

  Future<void> _createGroup() async {
    final name = await showPromptDialog(
      context,
      'Créer un groupe',
      'Nom du groupe',
    );
    if (!mounted || name == null) return;
    await runAction(
      context,
      () => context.read<GroupsProvider>().createGroup(name),
    );
  }

  Future<void> _openGroup(StudyGroup group) async {
    await context.pushNamed(AppRoutes.groupDetail, extra: group);
    if (mounted) await context.read<GroupsProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupsProvider>(
      builder: (context, provider, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Espace enseignant'),
          shape: const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        body: Board(
          title: 'Mes groupes',
          caption: 'Gérez vos classes, les quiz assignés et les résultats.',
          onRefresh: provider.load,
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RefreshActionButton(
                isRefreshing: provider.isRefreshing,
                onPressed: provider.load,
              ),
              FilledButton.icon(
                onPressed: _createGroup,
                icon: const Icon(LucideIcons.plus, size: 17),
                label: const Text('Nouveau groupe'),
              ),
            ],
          ),
          children: [
            StateSection(
              isLoading: provider.isLoading,
              error: provider.error,
              onRetry: provider.load,
              children: () => [
                if (provider.groups.isEmpty)
                  EmptyState(
                    'Aucun groupe créé.',
                    icon: LucideIcons.users,
                    action: OutlinedButton.icon(
                      onPressed: _createGroup,
                      icon: const Icon(LucideIcons.plus, size: 17),
                      label: const Text('Nouveau groupe'),
                    ),
                  )
                else
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, item) in provider.groups.indexed) ...[
                          if (i > 0) const Divider(height: 1),
                          ListTile(
                            leading: AvatarBadge(item.name, size: 36),
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text('${item.members.length} membre(s)'),
                            trailing: const Icon(
                              LucideIcons.chevronRight,
                              size: 18,
                            ),
                            onTap: () => _openGroup(item),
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
    );
  }
}
