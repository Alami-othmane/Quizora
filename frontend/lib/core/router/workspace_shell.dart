import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../features/attempts/providers/activity_provider.dart';
import '../../features/auth/models/auth_models.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/groups/providers/groups_provider.dart';
import '../../features/live/providers/live_provider.dart';
import '../../features/quizzes/providers/studio_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/ui_feedback.dart';
import '../widgets/app_layout.dart';
import '../widgets/common_widgets.dart';
import 'app_routes.dart';

enum WorkspaceTab {
  welcome(
    routeName: AppRoutes.welcome,
    path: AppRoutes.welcomePath,
    icon: LucideIcons.house,
    title: 'Accueil',
    shortTitle: 'Accueil',
  ),
  home(
    routeName: AppRoutes.home,
    path: AppRoutes.homePath,
    icon: LucideIcons.house,
    title: 'Accueil',
    shortTitle: 'Accueil',
  ),
  library(
    routeName: AppRoutes.library,
    path: AppRoutes.libraryPath,
    icon: LucideIcons.bookOpen,
    title: 'Bibliothèque',
    shortTitle: 'Quiz',
  ),
  live(
    routeName: AppRoutes.live,
    path: AppRoutes.livePath,
    icon: LucideIcons.zap,
    title: 'Direct',
    shortTitle: 'Direct',
  ),
  activity(
    routeName: AppRoutes.activity,
    path: AppRoutes.activityPath,
    icon: LucideIcons.chartColumn,
    title: 'Résultats',
    shortTitle: 'Résultats',
  ),
  studio(
    routeName: AppRoutes.studio,
    path: AppRoutes.studioPath,
    icon: LucideIcons.squarePen,
    title: 'Studio',
    shortTitle: 'Studio',
  );

  const WorkspaceTab({
    required this.routeName,
    required this.path,
    required this.icon,
    required this.title,
    required this.shortTitle,
  });

  final String routeName;
  final String path;
  final IconData icon;
  final String title;
  final String shortTitle;
}

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  Future<void> _editProfile(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final name = await showPromptDialog(
      context,
      'Modifier mon profil',
      'Nom affiché',
      initial: auth.profile?.name,
    );
    if (!context.mounted || name == null) return;
    await runAction(context, () => auth.updateProfileName(name));
  }

  void _signOut(BuildContext context) {
    context.read<AuthProvider>().logout();
    context.read<ActivityProvider>().reset();
    context.read<LiveRoomsProvider>().reset();
    context.read<StudioProvider>().reset();
    context.read<GroupsProvider>().reset();
    context.goNamed(AppRoutes.welcome);
  }

  List<WorkspaceTab> _tabsFor(UserProfile? profile) {
    if (profile == null) {
      return const [WorkspaceTab.welcome, WorkspaceTab.library];
    }
    return [
      WorkspaceTab.home,
      WorkspaceTab.library,
      WorkspaceTab.live,
      WorkspaceTab.activity,
      if (profile.role.canAuthor) WorkspaceTab.studio,
    ];
  }

  WorkspaceTab _selectedTab(List<WorkspaceTab> tabs) {
    for (final tab in tabs.reversed) {
      if (tab == WorkspaceTab.home) continue;
      if (location == tab.path || location.startsWith('${tab.path}/')) {
        return tab;
      }
    }
    return tabs.first;
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.select<AuthProvider, UserProfile?>(
      (a) => a.profile,
    );
    final tabs = _tabsFor(profile);
    final selectedTab = _selectedTab(tabs);
    final selectedIndex = tabs.indexOf(selectedTab).clamp(0, tabs.length - 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;
        final extended = constraints.maxWidth >= 1120;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: wide ? 64 : 58,
            title: InkWell(
              onTap: () => context.goNamed(
                profile == null ? AppRoutes.welcome : AppRoutes.home,
              ),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: BrandMark(),
              ),
            ),
            shape: const Border(bottom: BorderSide(color: AppColors.border)),
            actions: [
              if (profile == null) ...[
                if (wide)
                  TextButton(
                    onPressed: () => context.pushNamed<bool>(
                      AppRoutes.auth,
                      queryParameters: const {'mode': 'register'},
                    ),
                    child: const Text('Créer un compte'),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 14, left: 6),
                  child: FilledButton(
                    onPressed: () => context.pushNamed<bool>(AppRoutes.auth),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: const Text('Connexion'),
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: PopupMenuButton<String>(
                    tooltip: 'Mon compte',
                    onSelected: (action) => action == 'logout'
                        ? _signOut(context)
                        : _editProfile(context),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        enabled: false,
                        child: Text(
                          '${profile.name} · ${profile.role.label}',
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'profile',
                        child: Row(
                          children: [
                            Icon(LucideIcons.user, size: 16),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Modifier mon profil',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'logout',
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.logOut,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Déconnexion',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (wide) ...[
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 150,
                                  ),
                                  child: Text(
                                    profile.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.navy,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Text(
                                  profile.role.label,
                                  style: const TextStyle(
                                    color: AppColors.slateMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 10),
                          ],
                          AvatarBadge(profile.name, size: 34),
                          if (wide) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              LucideIcons.chevronDown,
                              size: 16,
                              color: AppColors.slate,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: Row(
            children: [
              if (wide) ...[
                NavigationRail(
                  extended: extended,
                  minExtendedWidth: 204,
                  minWidth: 74,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      context.goNamed(tabs[index].routeName),
                  leading: const SizedBox(height: 12),
                  destinations: [
                    for (final item in tabs)
                      NavigationRailDestination(
                        icon: Tooltip(
                          message: item.title,
                          child: Icon(item.icon, size: 20),
                        ),
                        selectedIcon: Icon(item.icon, size: 20),
                        label: Text(item.title),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: child),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : QuizoraBottomBar(
                  tabs: tabs,
                  selectedIndex: selectedIndex,
                  onSelected: (index) => context.goNamed(tabs[index].routeName),
                ),
        );
      },
    );
  }
}

class QuizoraBottomBar extends StatelessWidget {
  const QuizoraBottomBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<WorkspaceTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                for (final (index, tab) in tabs.indexed)
                  Expanded(
                    child: _BottomBarItem(
                      tab: tab,
                      selected: index == selectedIndex,
                      onTap: () => onSelected(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final WorkspaceTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.tealDark : AppColors.slateMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.title,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.tealSoft,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: selected ? AppColors.tealSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(tab.icon, size: 20, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              tab.shortTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
