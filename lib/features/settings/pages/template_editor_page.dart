import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'template_versions_page.dart';

enum _TemplateState { draft, preview, confirm }

class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({super.key});

  @override
  State<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends State<TemplateEditorPage> {
  final _messageController = TextEditingController(text: 'Thanks for choosing {business_name}.');
  _TemplateState _state = _TemplateState.draft;

  @override
  void dispose() { _messageController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDraft = _state == _TemplateState.draft;
    final isPreview = _state == _TemplateState.preview;
    return Scaffold(
      appBar: OwnerAppBar(title: isDraft ? strings.text('editReceiptTemplate') : isPreview ? strings.text('previewSmsTemplate') : strings.text('publishSmsTemplate')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SMS · Draft 03', style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              Expanded(
                child: isDraft
                    ? ListView(children: [Text(strings.text('message'), style: theme.textTheme.labelLarge), const SizedBox(height: 7), TextField(controller: _messageController, minLines: 3, maxLines: 6), const SizedBox(height: 14), Text(strings.text('allowedVariables'), style: theme.textTheme.labelLarge), Text('{business_name} · {pass_duration}')])
                    : isPreview
                        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(strings.text('testDataOnly'), style: theme.textTheme.bodySmall), const SizedBox(height: 14), Card(child: Padding(padding: const EdgeInsets.all(16), child: Text('Thanks for choosing Mikocheni Wi-Fi. Your pass lasts 12 hours.'))), const SizedBox(height: 10), Text(strings.text('noTestMessageSent'), style: theme.textTheme.bodySmall)])
                        : ListView(children: [NoticeCard(title: strings.text('newVersion'), message: strings.text('activeTemplateFutureMessages'), color: theme.colorScheme.primary, surface: theme.colorScheme.surfaceContainerHighest), const SizedBox(height: 8), Text(strings.text('noTestMessageSent'))]),
              ),
              PrimaryButton(
                label: isDraft ? strings.text('saveDraft') : isPreview ? strings.text('reviewPublishVersion') : strings.text('publishVersion'),
                onPressed: () {
                  if (isDraft) { setState(() => _state = _TemplateState.preview); }
                  else if (isPreview) { setState(() => _state = _TemplateState.confirm); }
                  else { Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const TemplateVersionsPage())); }
                },
              ),
              Center(child: SecondaryTextButton(label: strings.text(isDraft ? 'previewWithTestData' : isPreview ? 'backToDraft' : 'keepDraft'), onPressed: () => setState(() => _state = _TemplateState.draft))),
              if (_state == _TemplateState.confirm)
                TextButton(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const TemplateVersionsPage())), child: Text(strings.text('viewPublishedVersions'))),
            ],
          ),
        ),
      ),
    );
  }
}
