import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../network/api_client.dart';
import 'ui_feedback.dart';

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

Future<void> showQuizShareDialog(
  BuildContext context,
  ApiClient apiClient,
  String code,
) async {
  final link = apiClient.shareLink(code);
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
          onPressed: () => runAction(dialog, () async {
            await Clipboard.setData(ClipboardData(text: link));
            if (dialog.mounted) Navigator.pop(dialog);
            if (context.mounted) showNotice(context, 'Lien copié.');
          }),
          icon: const Icon(LucideIcons.copy, size: 17),
          label: const Text('Copier le lien'),
        ),
      ],
    ),
  );
}
