import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'template_versions_page.dart';

enum _TemplateState { draft, preview, confirm, published }

class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({super.key, required this.template});
  final Map<String, Object?> template;
  @override
  State<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends State<TemplateEditorPage> {
  late final TextEditingController _messageController;
  late Map<String, Object?> _template;
  _TemplateState _state = _TemplateState.draft;
  String? _previewText;
  String? _error;
  String? _publishKey;
  bool _busy = false;

  @override
  void initState() { super.initState(); _template = widget.template; _messageController = TextEditingController(text: _template['body']?.toString() ?? ''); }
  @override
  void dispose() { _messageController.dispose(); super.dispose(); }

  Future<void> _saveDraft() async {
    setState(() { _busy = true; _error = null; });
    try {
      _template = await context.read<OwnerSettingsRepository>().updateTemplate(templateId: _template['template_id'].toString(), body: {
        'channel': _template['channel']?.toString() ?? 'SMS',
        'name': _template['name']?.toString() ?? '',
        'subject': _template['subject'],
        'body': _messageController.text,
      });
      if (mounted) setState(() => _state = _TemplateState.preview);
    } catch (_) { if (mounted) setState(() => _error = AppStrings.of(context).text('templatesSaveFailed')); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _preview() async {
    setState(() { _busy = true; _error = null; });
    try {
      final variables = {for (final item in (_template['allowed_variables'] as List<Object?>? ?? const [])) item.toString(): 'TEST-${item.toString().toUpperCase()}'};
      final preview = await context.read<OwnerSettingsRepository>().previewTemplate(templateId: _template['template_id'].toString(), variables: variables);
      if (mounted) setState(() { _previewText = preview['rendered_body']?.toString() ?? ''; _state = _TemplateState.confirm; });
    } catch (_) { if (mounted) setState(() => _error = AppStrings.of(context).text('templatesPreviewFailed')); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _publish() async {
    final versionId = _template['draft_version_id']?.toString();
    if (versionId == null || versionId.isEmpty) { setState(() => _error = AppStrings.of(context).text('templateDraftMissing')); return; }
    setState(() { _busy = true; _error = null; });
    try {
      _publishKey ??= 'template-publish-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
      final result = await context.read<OwnerSettingsRepository>().publishTemplate(templateId: _template['template_id'].toString(), draftVersionId: versionId, idempotencyKey: _publishKey!);
      if (mounted && result['version_id'] != null) setState(() { _state = _TemplateState.published; _publishKey = null; });
    } catch (_) { if (mounted) setState(() => _error = AppStrings.of(context).text('templatesPublishFailed')); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final draft = _state == _TemplateState.draft;
    final preview = _state == _TemplateState.preview;
    final published = _state == _TemplateState.published;
    final title = draft ? strings.text('editReceiptTemplate') : preview ? strings.text('previewSmsTemplate') : published ? strings.text('publishVersion') : strings.text('publishSmsTemplate');
    return Scaffold(appBar: OwnerAppBar(title: title), body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${_template['channel'] ?? ''} · ${strings.text('templateVersion')} ${_template['published_version_number'] ?? '-'}', style: theme.textTheme.bodySmall),
      const SizedBox(height: 14),
      Expanded(child: draft ? ListView(children: [Text(strings.text('message'), style: theme.textTheme.labelLarge), const SizedBox(height: 7), TextField(controller: _messageController, minLines: 3, maxLines: 6), const SizedBox(height: 14), Text(strings.text('allowedVariables'), style: theme.textTheme.labelLarge), Text((_template['allowed_variables'] as List<Object?>? ?? const []).map((item) => '{{${item.toString()}}}').join(' · '))]) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_state == _TemplateState.preview) Text(strings.text('noTestMessageSent')),
        if (_state == _TemplateState.confirm) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(_previewText ?? ''))),
        if (published) NoticeCard(title: strings.text('newVersion'), message: strings.text('activeTemplateFutureMessages'), color: theme.colorScheme.primary, surface: theme.colorScheme.surfaceContainerHighest),
        if (_error != null) Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
      ])),
      PrimaryButton(label: _busy ? strings.text('loading') : draft ? strings.text('saveDraft') : preview ? strings.text('previewWithTestData') : _state == _TemplateState.confirm ? strings.text('publishVersion') : strings.text('viewPublishedVersions'), onPressed: _busy ? null : draft ? _saveDraft : preview ? _preview : _state == _TemplateState.confirm ? _publish : () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => TemplateVersionsPage(templateId: _template['template_id'].toString())))),
      Center(child: SecondaryTextButton(label: strings.text(draft ? 'backToDraft' : 'keepDraft'), onPressed: () => setState(() => _state = _TemplateState.draft))),
    ]))));
  }
}
