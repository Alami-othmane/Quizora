import 'package:flutter/material.dart';

import 'api.dart';
import 'attempts.dart';
import 'auth.dart';
import 'components.dart';
import 'dashboard.dart';
import 'library.dart';
import 'live.dart';
import 'studio.dart';
import 'ui.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.api, this.shareCode});
  final QuizoraApi? api;
  final String? shareCode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Quizora',
    debugShowCheckedModeBanner: false,
    theme: quizoraTheme(),
    home: Workspace(
      api: api,
      shareCode: shareCode ?? Uri.base.queryParameters['quiz'],
    ),
  );
}

enum WorkspaceSection {
  home(Icons.space_dashboard_outlined, 'Accueil', 'Accueil'),
  library(Icons.grid_view_rounded, 'Bibliothèque', 'Quiz'),
  live(Icons.bolt_outlined, 'Compétitions', 'Direct'),
  activity(Icons.insights_outlined, 'Mon activité', 'Activité'),
  studio(Icons.dashboard_customize_outlined, 'Studio', 'Studio');

  const WorkspaceSection(this.icon, this.title, this.shortTitle);
  final IconData icon;
  final String title;
  final String shortTitle;
}

class Workspace extends StatefulWidget {
  const Workspace({super.key, this.api, this.shareCode});
  final QuizoraApi? api;
  final String? shareCode;

  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  late final api = widget.api ?? QuizoraApi();
  Json? profile;
  late WorkspaceSection selected = widget.shareCode == null
      ? WorkspaceSection.home
      : WorkspaceSection.library;
  Future<bool>? login;

  @override
  void dispose() {
    if (widget.api == null) api.close();
    super.dispose();
  }

  Future<bool> authenticate() async {
    if (profile != null) return true;
    return await (login ??= openAuth().whenComplete(() => login = null));
  }

  Future<bool> openAuth() async {
    final session = await Navigator.of(context)
        .push<Json>(MaterialPageRoute(builder: (_) => AuthPage(api: api)));
    if (!mounted || session == null) return false;
    api.token = session['token'] as String;
    setState(() => profile = session['profile'] as Json);
    return true;
  }

  Future<void> editProfile() async {
    final name = await prompt(
      context,
      'Modifier mon profil',
      'Nom affiché',
      initial: profile?['name'] as String?,
    );
    if (!mounted || name == null) return;
    await perform(context, () async {
      final updated = await api.put('/profile', {'name': name});
      if (mounted) setState(() => profile = updated);
    });
  }

  void signOut() {
    api.token = null;
    setState(() {
      profile = null;
      selected = WorkspaceSection.home;
    });
  }

  Future<void> select(WorkspaceSection section) async {
    if (section != WorkspaceSection.home &&
        section != WorkspaceSection.library &&
        !await authenticate()) {
      return;
    }
    if (mounted) setState(() => selected = section);
  }

  @override
  Widget build(BuildContext context) {
    final role = profile?['role'];
    final author = role == 'TEACHER' || role == 'CREATOR';
    final tabs = WorkspaceSection.values
        .where((section) => section != WorkspaceSection.studio || author)
        .toList();
    final page = switch (selected) {
      WorkspaceSection.home => Dashboard(
        api: api,
        profile: profile,
        authenticate: authenticate,
        library: () => select(WorkspaceSection.library),
        live: () => select(WorkspaceSection.live),
        activity: () => select(WorkspaceSection.activity),
        editProfile: editProfile,
      ),
      WorkspaceSection.live => LivePage(
        api: api,
        profile: profile!,
        canHost: author,
      ),
      WorkspaceSection.activity => ActivityPage(api: api),
      WorkspaceSection.studio => Studio(api: api, teacher: role == 'TEACHER'),
      WorkspaceSection.library => Library(
        api: api,
        authenticate: authenticate,
        shareCode: widget.shareCode,
      ),
    };
    final name = profile?['name'] as String?;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;
        final extended = constraints.maxWidth >= 1120;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 66,
            title: const BrandMark(),
            shape: const Border(bottom: BorderSide(color: border)),
            actions: [
              if (name == null)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: FilledButton.tonalIcon(
                    onPressed: authenticate,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('Connexion'),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 15),
                  child: PopupMenuButton<String>(
                    tooltip: 'Mon compte',
                    onSelected: (action) =>
                        action == 'logout' ? signOut() : editProfile(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        enabled: false,
                        child: Text('$name · ${label(role)}'),
                      ),
                      const PopupMenuItem(
                        value: 'profile',
                        child: Text('Modifier mon profil'),
                      ),
                      const PopupMenuItem(
                        value: 'logout',
                        child: Text('Déconnexion'),
                      ),
                    ],
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (wide) ...[
                          SizedBox(
                            width: 134,
                            child: Text(
                              name,
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: ink),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        AvatarBadge(name, size: 36),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: muted,
                        ),
                      ],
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
                  minExtendedWidth: 198,
                  minWidth: 74,
                  selectedIndex: tabs.indexOf(selected),
                  onDestinationSelected: (index) => select(tabs[index]),
                  leading: const SizedBox(height: 15),
                  destinations: [
                    for (final item in tabs)
                      NavigationRailDestination(
                        icon: Tooltip(
                          message: item.title,
                          child: Icon(item.icon),
                        ),
                        label: Text(item.title),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1, color: border),
              ],
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: KeyedSubtree(key: ValueKey(selected), child: page),
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  height: 68,
                  selectedIndex: tabs.indexOf(selected),
                  labelBehavior:
                      NavigationDestinationLabelBehavior.onlyShowSelected,
                  onDestinationSelected: (index) => select(tabs[index]),
                  destinations: [
                    for (final item in tabs)
                      NavigationDestination(
                        icon: Icon(item.icon),
                        label: item.shortTitle,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [lavender, Color(0xff8c69ec)]),
          borderRadius: BorderRadius.circular(11),
          boxShadow: const [
            BoxShadow(color: Color(0x408e67f0), blurRadius: 13),
          ],
        ),
        child: const Icon(
          Icons.bolt_rounded,
          color: Color(0xff19112b),
          size: 23,
        ),
      ),
      const SizedBox(width: 10),
      const Flexible(
        child: Text(
          'Quizora',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: ink,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -.9,
          ),
        ),
      ),
    ],
  );
}
