import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'api.dart';

import 'theme.dart';

export 'theme.dart';

String label(Object? value) => switch (value) {
  'PARTICIPANT' => 'Participant',
  'CREATOR' => 'Créateur',
  'TEACHER' => 'Enseignant',
  'EASY' => 'Facile',
  'MEDIUM' => 'Intermédiaire',
  'HARD' => 'Difficile',
  'PUBLIC' => 'Public',
  'PRIVATE' => 'Privé',
  'ACTIVE' => 'En cours',
  'PENDING_REVIEW' => 'Correction en attente',
  'COMPLETED' => 'Terminé',
  'LOBBY' => 'Salle d’attente',
  'REVEAL' => 'Classement',
  'FINISHED' => 'Résultats finaux',
  'CANCELLED' => 'Annulé',
  _ => value?.toString() ?? '',
};

void notice(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message.toString())));
}

Future<void> perform(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    if (context.mounted) notice(context, error);
  }
}

Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .018),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
      ),
    );

class Board extends StatelessWidget {
  const Board({
    super.key,
    required this.title,
    required this.children,
    this.caption,
    this.trailing,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  });

  final String title;
  final String? caption;
  final Widget? trailing;
  final List<Widget> children;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1420),
        child: ListView(
          keyboardDismissBehavior: keyboardDismissBehavior,
          padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width < 600 ? 12 : 22,
            22,
            MediaQuery.sizeOf(context).width < 600 ? 12 : 22,
            38,
          ),
          children: [
            if (title.isNotEmpty) ...[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 18,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: typography.headlineMedium),
                      if (caption != null) ...[
                        const SizedBox(height: 4),
                        Text(caption!, style: typography.bodyLarge),
                      ],
                    ],
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 20),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color ?? surfaceRaised, color ?? surface],
      ),
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x38000000),
          blurRadius: 20,
          offset: Offset(0, 9),
        ),
      ],
    ),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        Icon(icon, size: 34, color: violet),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );
}

class AsyncContent<T> extends StatelessWidget {
  const AsyncContent({
    super.key,
    required this.future,
    required this.onRetry,
    required this.builder,
  });
  final Future<T> future;
  final VoidCallback onRetry;
  final List<Widget> Function(T) builder;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Chargement'),
          ),
        );
      }
      if (snapshot.hasError) {
        return Panel(
          child: Column(
            children: [
              Semantics(
                liveRegion: true,
                child: Text(snapshot.error.toString()),
              ),
              TextButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: builder(snapshot.data as T),
      );
    },
  );
}

class Prompt extends StatefulWidget {
  const Prompt({
    super.key,
    required this.title,
    required this.field,
    this.initial,
  });
  final String title;
  final String field;
  final String? initial;

  @override
  State<Prompt> createState() => _PromptState();
}

class _PromptState extends State<Prompt> {
  late final field = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void confirm() {
    final value = field.text.trim();
    if (value.isNotEmpty) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      autofocus: true,
      decoration: InputDecoration(labelText: widget.field),
      controller: field,
      onSubmitted: (_) => confirm(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: confirm, child: const Text('Valider')),
    ],
  );
}

Future<String?> prompt(
  BuildContext context,
  String title,
  String field, {
  String? initial,
}) => showDialog<String>(
  context: context,
  builder: (_) => Prompt(title: title, field: field, initial: initial),
);

DropdownMenuItem<String> option(String value) =>
    DropdownMenuItem(value: value, child: Text(label(value)));

String scoreLabel(Json row) => row['score'] == null
    ? label(row['status'])
    : "${row['score']} / ${row['maxScore']} · ${label(row['status'])}";

Future<void> exportFile(
  BuildContext context,
  Uint8List bytes,
  String filename,
  String mime,
) async {
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mime)],
      fileNameOverrides: [filename],
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}

Future<void> showQuizShare(
  BuildContext context,
  QuizoraApi api,
  String code,
) async {
  final link = api.shareLink(code);
  await showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Partager le quiz'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText('Code $code'),
          const SizedBox(height: 12),
          SelectableText(link),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Fermer'),
        ),
        FilledButton.icon(
          onPressed: () => perform(dialog, () async {
            await Clipboard.setData(ClipboardData(text: link));
            if (dialog.mounted) Navigator.pop(dialog);
            if (context.mounted) notice(context, 'Lien copié.');
          }),
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copier le lien'),
        ),
      ],
    ),
  );
}
