import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_exporter.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../../core/widgets/app_layout.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../quizzes/models/quiz_models.dart';
import '../models/assistance_models.dart';
import '../providers/assistance_provider.dart';
import '../repositories/assistance_repository.dart';
import '../widgets/proposal_editor_dialog.dart';

class AssistanceScreen extends StatelessWidget {
  const AssistanceScreen({super.key, required this.draft});

  final QuizDraft draft;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AssistanceProvider(context.read<AssistanceRepository>())
            ..loadCapability(),
      child: _AssistanceBody(draft: draft),
    );
  }
}

class _AssistanceBody extends StatefulWidget {
  const _AssistanceBody({required this.draft});

  final QuizDraft draft;

  @override
  State<_AssistanceBody> createState() => _AssistanceBodyState();
}

class _AssistanceBodyState extends State<_AssistanceBody> {
  final _theme = TextEditingController();

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  Future<void> _pickFile({required bool pdf}) async {
    final provider = context.read<AssistanceProvider>();
    await runAction(context, () async {
      final file = await openFile(
        acceptedTypeGroups: [
          pdf
              ? const XTypeGroup(
                  label: 'PDF',
                  extensions: ['pdf'],
                  mimeTypes: ['application/pdf'],
                )
              : const XTypeGroup(
                  label: 'Excel',
                  extensions: ['xlsx'],
                  mimeTypes: [ApiConstants.excelMime],
                ),
        ],
      );
      if (file == null) return;
      final length = await file.length();
      final bytes = await file.readAsBytes();
      if (pdf) {
        await provider.generateFromPdf(
          bytes: bytes,
          filename: file.name,
          byteLength: length,
        );
      } else {
        await provider.previewExcel(
          bytes: bytes,
          filename: file.name,
          byteLength: length,
        );
      }
    });
  }

  Future<void> _generateFromTheme() async {
    final text = _theme.text.trim();
    if (text.isEmpty) {
      showNotice(context, 'Indiquez un thème de génération.');
      return;
    }
    await runAction(
      context,
      () => context.read<AssistanceProvider>().generateFromTheme(text),
    );
  }

  Future<void> _downloadTemplate() => runAction(context, () async {
    final data = await context.read<AssistanceProvider>().downloadTemplate();
    if (mounted) {
      await exportFile(
        context,
        data,
        'quizora-questions.xlsx',
        ApiConstants.excelMime,
      );
    }
  });

  Future<void> _editQuestion(int index, QuestionModel question) async {
    final revision = await showDialog<QuestionModel>(
      context: context,
      builder: (_) => ProposalEditorDialog(question: question),
    );
    if (mounted && revision != null) {
      context.read<AssistanceProvider>().updateQuestion(index, revision);
    }
  }

  Future<void> _approve() => runAction(context, () async {
    await context.read<AssistanceProvider>().approveProposal(widget.draft.id);
    if (mounted) {
      showNotice(context, 'Questions ajoutées au brouillon.');
      Navigator.pop(context);
    }
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AssistanceProvider>(
      builder: (context, provider, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Studio'),
          shape: const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        body: Board(
          title: 'Importer ou générer',
          caption: widget.draft.content.title,
          maxWidth: 880,
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeading(
                    'Importer des QCM',
                    icon: LucideIcons.fileSpreadsheet,
                  ),
                  const Text(
                    'Remplissez le modèle Excel. Dans la colonne corrects, saisissez les positions des bonnes réponses, par exemple 1,3.',
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _downloadTemplate,
                        icon: const Icon(LucideIcons.download, size: 17),
                        label: const Text('Télécharger le modèle'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: provider.isBusy
                            ? null
                            : () => _pickFile(pdf: false),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.tealSoft,
                          foregroundColor: AppColors.tealDark,
                        ),
                        icon: const Icon(LucideIcons.upload, size: 17),
                        label: const Text('Choisir un fichier .xlsx'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            StateSection(
              isLoading: provider.capabilityLoading,
              error: provider.capabilityError,
              onRetry: provider.loadCapability,
              children: () => [
                if (provider.capability?.aiEnabled == true)
                  _aiPanel(provider)
                else
                  const Panel(
                    color: AppColors.surfaceSubtle,
                    child: Text(
                      'La génération IA est désactivée sur ce serveur.',
                    ),
                  ),
              ],
            ),
            if (provider.isBusy)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (provider.proposal case final QuestionProposal proposal)
              ..._reviewSection(context, provider, proposal),
          ],
        ),
      ),
    );
  }

  Widget _aiPanel(AssistanceProvider provider) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Génération assistée', icon: LucideIcons.sparkles),
        const Text(
          'Le thème ou un extrait du PDF sera envoyé au fournisseur IA configuré.',
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 110,
              child: DropdownButtonFormField<int>(
                initialValue: provider.count,
                decoration: const InputDecoration(labelText: 'Questions'),
                items: [
                  for (var i = 1; i <= 10; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: provider.isBusy
                    ? null
                    : (value) => provider.setCount(value!),
              ),
            ),
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<QuizDifficulty>(
                initialValue: provider.difficulty,
                decoration: const InputDecoration(labelText: 'Difficulté'),
                items: [
                  for (final item in QuizDifficulty.values)
                    DropdownMenuItem(value: item, child: Text(item.label)),
                ],
                onChanged: provider.isBusy
                    ? null
                    : (value) => provider.setDifficulty(value!),
              ),
            ),
            SizedBox(
              width: 145,
              child: DropdownButtonFormField<String>(
                initialValue: provider.language,
                decoration: const InputDecoration(labelText: 'Langue'),
                items: const [
                  DropdownMenuItem(value: 'fr', child: Text('Français')),
                  DropdownMenuItem(value: 'en', child: Text('Anglais')),
                  DropdownMenuItem(value: 'ar', child: Text('Arabe')),
                ],
                onChanged: provider.isBusy
                    ? null
                    : (value) => provider.setLanguage(value!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _theme,
          enabled: !provider.isBusy,
          maxLength: 500,
          decoration: const InputDecoration(labelText: 'Thème'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.tonal(
              onPressed: provider.isBusy ? null : _generateFromTheme,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.tealSoft,
                foregroundColor: AppColors.tealDark,
              ),
              child: const Text('Générer par thème'),
            ),
            OutlinedButton(
              onPressed: provider.isBusy ? null : () => _pickFile(pdf: true),
              child: const Text('Générer depuis un PDF'),
            ),
          ],
        ),
      ],
    ),
  );

  List<Widget> _reviewSection(
    BuildContext context,
    AssistanceProvider provider,
    QuestionProposal proposal,
  ) {
    final acceptable = proposal.isAcceptable;
    return [
      const SizedBox(height: 12),
      SectionHeading(
        'Vérifier les questions',
        icon: LucideIcons.listChecks,
        action: Tag(
          'Source · ${proposal.reference}',
          color: AppColors.slate,
          backgroundColor: AppColors.surfaceSubtle,
        ),
      ),
      if (proposal.errors.isNotEmpty)
        Panel(
          color: AppColors.warningSoft,
          borderColor: AppColors.warning.withValues(alpha: 0.35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Corrigez le classeur, puis importez-le à nouveau.',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              for (final error in proposal.errors)
                Text('Ligne ${error.row} · ${error.message}'),
            ],
          ),
        ),
      for (final (index, question) in provider.questions.indexed)
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      question.prompt,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tag('${question.points} pts'),
                ],
              ),
              const SizedBox(height: 8),
              for (final (choice, value) in question.choices.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        question.correct.contains(choice)
                            ? LucideIcons.circleCheck
                            : LucideIcons.circle,
                        size: 16,
                        color: question.correct.contains(choice)
                            ? AppColors.success
                            : AppColors.slateMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          value,
                          style: const TextStyle(color: AppColors.navy),
                        ),
                      ),
                    ],
                  ),
                ),
              if (acceptable) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: provider.isBusy
                          ? null
                          : () => _editQuestion(index, question),
                      child: const Text('Modifier'),
                    ),
                    TextButton(
                      onPressed: provider.isBusy
                          ? null
                          : () => provider.removeQuestion(index),
                      child: const Text('Écarter'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      if (acceptable)
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: provider.isBusy || provider.questions.isEmpty
                ? null
                : _approve,
            child: const Text('Valider et ajouter au brouillon'),
          ),
        ),
    ];
  }
}
