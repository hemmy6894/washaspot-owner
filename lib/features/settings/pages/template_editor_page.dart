import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';
import 'template_versions_page.dart';

class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({super.key, this.template});
  final RecordData? template;
  @override
  State<TemplateEditorPage> createState() => _Editor();
}

class _Editor extends State<TemplateEditorPage> {
  late RecordData? saved = widget.template;
  late final title = TextEditingController(text: saved?['name'] as String?);
  late final body = TextEditingController(text: saved?['body'] as String?);
  late final subject = TextEditingController(
    text: saved?['subject'] as String?,
  );
  late String channel = saved?['channel'] as String? ?? 'SMS';
  String get id => saved!['template_id'] as String;
  bool get email => channel == 'EMAIL';
  IconData get icon => email ? Icons.mail_outline_rounded : Icons.sms_outlined;
  String? get draftId => saved?['draft_version_id'] as String?;
  String? get heading => email ? subject.text.trim() : null;
  bool get dirty =>
      body.text.trim() != (saved?['body'] ?? '') ||
      title.text.trim() != (saved?['name'] ?? '') ||
      (email && heading != (saved?['subject'] ?? ''));
  bool get valid =>
      title.text.trim().isNotEmpty &&
      body.text.trim().isNotEmpty &&
      (!email || heading!.isNotEmpty) &&
      (dirty || draftId != null || livePreview);
  bool get livePreview =>
      !dirty && draftId == null && saved?['published_version_number'] is int;
  RecordData? preview;
  String key = settingsKey();
  bool busy = false, published = false, savedBeforePreview = false;
  Object? error;
  bool get conflict =>
      error is OwnerRepositoryException &&
      (error as OwnerRepositoryException).apiCode == 'TEMPLATE_DRAFT_CONFLICT';

  @override
  void initState() {
    super.initState();
    for (final field in [title, subject, body]) {
      field.addListener(changed);
    }
  }

  void changed() {
    setState(() {
      if (!conflict) error = null;
      if (dirty) savedBeforePreview = false;
    });
  }

  @override
  void dispose() {
    for (final field in [title, subject, body]) {
      field.removeListener(changed);
      field.dispose();
    }
    super.dispose();
  }

  Map<String, (String, String)> fields(SettingsLayout u) => {
    'guest_name': (u.l('Guest name', 'Jina la mteja'), 'Amina'),
    'pass_code': (u.l('Pass code', 'Msimbo wa vocha'), 'MFANO123'),
    'pass_duration': (u.l('Duration', 'Muda'), u.l('12 hours', 'Saa 12')),
    'plan_name': (u.l('Bundle', 'Kifurushi'), 'Wi-Fi'),
    'price_amount': (u.l('Price', 'Bei'), '500'),
    'currency': (u.l('Currency', 'Sarafu'), 'TZS'),
    'business_name': (u.l('Business', 'Biashara'), u.brand),
    'site_name': (
      u.l('Location', 'Eneo'),
      u.l('Sample location', 'Eneo la mfano'),
    ),
    'support_phone': (u.l('Support phone', 'Simu ya msaada'), '07XX XXX XXX'),
  };

  Future<void> insertField(
    SettingsLayout u,
    TextEditingController target,
  ) async {
    final selection = target.selection;
    FocusScope.of(context).unfocus();
    final field = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: u.surface,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: u.col([
            u.lane([
              Expanded(child: u.h(u.l('Insert detail', 'Ongeza taarifa'))),
              CloseButton(onPressed: () => Navigator.pop(ctx)),
            ]),
            u.gap(10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in fields(u).entries)
                  ActionChip(
                    label: Text(f.value.$1),
                    onPressed: () => Navigator.pop(ctx, f.key),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
    if (!mounted || field == null) return;
    final token = '{{$field}}';
    final start = selection.isValid ? selection.start : target.text.length;
    final text = target.text.replaceRange(
      start,
      selection.isValid ? selection.end : start,
      token,
    );
    if (text.runes.length > (target == body ? 5000 : 180)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            u.l('Shorten the text first.', 'Punguza maandishi kwanza.'),
          ),
        ),
      );
      return;
    }
    target.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
  }

  RecordData? lastCreate;

  Future<void> save(SettingsLayout u) async {
    if (busy || !valid || conflict || !u.canManage) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = context.read<OwnerSettingsRepository>();
      final input = {
        'channel': channel,
        'name': title.text.trim(),
        'body': body.text.trim(),
        'subject': heading,
      };
      if (saved == null || dirty) {
        final RecordData result;
        if (saved == null) {
          if (lastCreate != null &&
              input.entries.any((e) => lastCreate![e.key] != e.value)) {
            key = settingsKey();
          }
          lastCreate = input;
          result = await repo.createTemplate(idempotencyKey: key, body: input);
        } else {
          result = await repo.updateTemplate(
            templateId: id,
            body: {
              ...input,
              'expected_draft_version_id': draftId,
              'expected_published_version_number':
                  saved!['published_version_number'],
            },
          );
        }
        requireReply(
          result['template_id'] is String &&
              (result['template_id'] as String).isNotEmpty &&
              (saved == null || result['template_id'] == id) &&
              result['draft_version_id'] is String &&
              (result['draft_version_id'] as String).isNotEmpty &&
              result['draft_version_id'] != draftId &&
              input.entries.every((e) => result[e.key] == e.value),
        );
        saved = result;
        savedBeforePreview = true;
        key = settingsKey();
      }
      if (!mounted) return;
      final samples = fields(u);
      final result = await repo.previewTemplate(
        templateId: id,
        variables: {
          for (final k in settingStrings(saved!['allowed_variables']))
            if (samples.containsKey(k)) k: samples[k]!.$2,
        },
      );
      requireReply(
        result['sent'] == false &&
            result['version_id'] is String &&
            (livePreview
                ? result['status'] == 'PUBLISHED' &&
                      result['version_number'] ==
                          saved!['published_version_number'] &&
                      result['template_id'] == id
                : result['version_id'] == draftId &&
                      (result['status'] == null ||
                          result['status'] == 'DRAFT')) &&
            (result['template_id'] == null || result['template_id'] == id) &&
            result['rendered_body'] is String &&
            (result['rendered_body'] as String).trim().isNotEmpty &&
            (!email ||
                (result['rendered_subject'] is String &&
                    (result['rendered_subject'] as String).trim().isNotEmpty)),
      );
      preview = result;
      savedBeforePreview = false;
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> publish(SettingsLayout u) async {
    if (busy ||
        published ||
        conflict ||
        !u.canManage ||
        draftId == null ||
        preview?['version_id'] != draftId) {
      return;
    }
    final ok = await u.confirm(
      u.l('Publish this message?', 'Chapisha ujumbe huu?'),
      u.l(
        'Only future messages will change.',
        'Ujumbe mpya pekee ndio utabadilika.',
      ),
      body: [u.summary(icon, title.text.trim(), channelLabel(u))],
    );
    if (!ok ||
        !mounted ||
        busy ||
        context.read<AppController>().owner?.roles.contains('ACCOUNT_OWNER') !=
            true) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await context
          .read<OwnerSettingsRepository>()
          .publishTemplate(
            templateId: id,
            draftVersionId: draftId!,
            idempotencyKey: key,
          );
      final number = result['published_version_number'];
      requireReply(
        result['template_id'] == id &&
            result['version_id'] == draftId &&
            result['status'] == 'PUBLISHED' &&
            result['draft_version_id'] == null &&
            number is int &&
            result['version_number'] == number &&
            number > ((saved!['published_version_number'] as int?) ?? 0),
      );
      published = true;
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void edit() => setState(() {
    preview = null;
    if (!conflict) error = null;
  });

  Future<void> leave(SettingsLayout u) async {
    if (busy) return;
    if (preview != null && !published && !conflict) {
      edit();
      return;
    }
    if (dirty &&
        !await u.confirm(
          u.l('Discard changes?', 'Uache mabadiliko?'),
          u.l(
            'Unsaved text will be lost.',
            'Maandishi yasiyohifadhiwa yatapotea.',
          ),
          action: u.l('Discard', 'Acha mabadiliko'),
        )) {
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  String channelLabel(SettingsLayout u) =>
      email ? u.l('Email', 'Barua pepe') : 'SMS';

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final versions = u.l('Version history', 'Matoleo ya awali');
    void history() => u.open(
      TemplateVersionsPage(
        templateId: id,
        name: title.text.trim(),
        channel: channel,
      ),
    );
    final enabled = !busy && u.canManage;
    if (!u.canManage) {
      return u.page(u.messages, [
        u.failure(const OwnerRepositoryException('permissionDenied')),
      ]);
    }
    return PopScope(
      canPop: !busy && !dirty && (preview == null || published || conflict),
      onPopInvokedWithResult: (popped, _) {
        if (!popped) leave(u);
      },
      child: preview != null
          ? u.page(
              u.l('Message preview', 'Hakiki ujumbe'),
              [
                if (error != null) ...[u.warning(error), u.gap(14)],
                u.h(title.text.trim()),
                u.gap(12),
                u.box(
                  u.col([
                    u.lane([
                      u.disc(icon),
                      u.sp(12),
                      Expanded(
                        child: u.col([
                          u.txt(u.brand, 17, u.ink, heavy),
                          u.txt(channelLabel(u), 14, u.muted),
                        ]),
                      ),
                    ]),
                    u.gap(18),
                    if (preview!['rendered_subject'] case String s) ...[
                      u.txt(s, 16, u.ink, bold),
                      u.gap(12),
                    ],
                    u.box(
                      u.txt(
                        preview!['rendered_body'] as String,
                        16,
                        u.ink,
                        reg,
                      ),
                      fill: u.mint,
                      shadow: false,
                    ),
                  ]),
                ),
                u.gap(18),
                if (published)
                  u.banner(Icons.check_rounded, u.live, title.text.trim())
                else
                  u.note(
                    Icons.info_outline_rounded,
                    u.l(
                      'No message has been sent.',
                      'Hakuna ujumbe uliotumwa.',
                    ),
                  ),
              ],
              onBack: () => leave(u),
              actions: [
                if (conflict)
                  u.primary(u.messages, onPressed: () => leave(u))
                else if (livePreview)
                  u.primary(
                    u.l('Back to editor', 'Rudi kuhariri'),
                    ic: Icons.edit_outlined,
                    onPressed: edit,
                  )
                else if (published)
                  u.primary(
                    versions,
                    ic: Icons.history_rounded,
                    onPressed: history,
                  )
                else ...[
                  u.primary(
                    u.publish,
                    ic: Icons.check_rounded,
                    loading: busy,
                    onPressed: enabled ? () => publish(u) : null,
                  ),
                  u.secondary(
                    u.l('Edit draft', 'Hariri rasimu'),
                    onPressed: busy ? null : edit,
                  ),
                ],
              ],
            )
          : u.page(
              saved == null
                  ? u.l('New template', 'Kiolezo kipya')
                  : u.l('Edit message', 'Hariri ujumbe'),
              [
                if (error != null) ...[
                  if (savedBeforePreview && !conflict)
                    u.note(
                      Icons.info_outline_rounded,
                      u.l(
                        'Draft saved. Preview unavailable.',
                        'Rasimu imehifadhiwa. Hakiki haipatikani.',
                      ),
                      warn: true,
                    )
                  else
                    u.warning(error),
                  u.gap(14),
                ],
                if (saved == null) ...[
                  Wrap(
                    spacing: 10,
                    children: [
                      for (final c in ['SMS', 'EMAIL'])
                        ChoiceChip(
                          label: Text(
                            c == 'SMS' ? 'SMS' : u.l('Email', 'Barua pepe'),
                          ),
                          selected: channel == c,
                          onSelected: enabled
                              ? (_) => setState(() {
                                  channel = c;
                                  error = null;
                                })
                              : null,
                        ),
                    ],
                  ),
                  u.gap(14),
                  u.field(
                    u.l('Template name', 'Jina la kiolezo'),
                    title,
                    enabled: enabled,
                    limit: 120,
                  ),
                ] else
                  u.summary(
                    icon,
                    title.text,
                    channelLabel(u),
                    state: draftId != null ? u.draft : u.live,
                    level: draftId != null ? 1 : 0,
                  ),
                u.gap(14),
                if (email) ...[
                  field(u, subject, u.l('Subject', 'Kichwa'), enabled),
                  u.gap(10),
                ],
                field(u, body, u.l('Message', 'Ujumbe'), enabled),
                if (saved != null) ...[
                  u.gap(15),
                  u.group([
                    u.tap(
                      u.menu(Icons.history_rounded, versions),
                      busy ? null : history,
                    ),
                  ]),
                ],
              ],
              onBack: () => leave(u),
              actions: [
                if (conflict)
                  u.primary(u.messages, onPressed: () => leave(u))
                else ...[
                  if (!valid && !busy) ...[
                    u.note(
                      Icons.info_outline_rounded,
                      title.text.trim().isEmpty
                          ? u.l(
                              'Enter a template name.',
                              'Andika jina la kiolezo.',
                            )
                          : email && heading!.isEmpty
                          ? u.l(
                              'Enter an email subject.',
                              'Andika kichwa cha barua pepe.',
                            )
                          : u.l('Write a message.', 'Andika ujumbe.'),
                    ),
                    u.gap(10),
                  ],
                  Opacity(
                    opacity: valid || busy ? 1 : 0.48,
                    child: u.primary(
                      savedBeforePreview || livePreview
                          ? u.preview
                          : u.l('Save draft', 'Hifadhi rasimu'),
                      ic: savedBeforePreview || livePreview
                          ? Icons.visibility_outlined
                          : Icons.save_outlined,
                      loading: busy,
                      onPressed: enabled && valid ? () => save(u) : null,
                    ),
                  ),
                ],
                u.secondary(u.cancel, onPressed: busy ? null : () => leave(u)),
              ],
            ),
    );
  }

  Widget field(
    SettingsLayout u,
    TextEditingController controller,
    String label,
    bool enabled,
  ) {
    final message = controller == body;
    return u.col([
      u.lane([
        Expanded(child: u.h(label)),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: u.dark ? foam : u.accent,
          ),
          onPressed: enabled ? () => insertField(u, controller) : null,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(u.l('Insert detail', 'Ongeza taarifa')),
        ),
      ]),
      TextField(
        controller: controller,
        enabled: enabled,
        minLines: message ? 5 : 1,
        maxLines: message ? null : 1,
        maxLength: message ? 5000 : 180,
        decoration: u.decoration(),
        style: TextStyle(fontSize: 16, color: u.ink),
      ),
    ]);
  }
}
