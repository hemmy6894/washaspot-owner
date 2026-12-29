import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';

import 'template_versions_page.dart';

class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({super.key, required this.template});
  final RecordData template;
  @override
  State<TemplateEditorPage> createState() => _Editor();
}

class _Editor extends State<TemplateEditorPage> {
  late final body = TextEditingController(
    text: widget.template['body'] as String?,
  );
  late final subject = TextEditingController(
    text: widget.template['subject'] as String?,
  );
  String get id => widget.template['template_id'] as String;
  String get name => widget.template['name'] as String;
  String get channel => widget.template['channel'] as String;
  RecordData? draft, preview;
  String key = settingsKey();
  bool busy = false, published = false;
  Object? error;
  @override
  void dispose() {
    body.dispose();
    subject.dispose();
    super.dispose();
  }

  Future<void> save(SettingsLayout u) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = context.read<OwnerSettingsRepository>();
      final msg = body.text.trim(), heading = subject.text.trim();
      requireReply(msg.isNotEmpty);
      if (draft == null ||
          draft!['body'] != msg ||
          (draft!['subject'] ?? '') != heading) {
        final result = await repo.updateTemplate(
          templateId: id,
          body: {
            'channel': channel,
            'name': name,
            'body': msg,
            'subject': heading.isEmpty ? null : heading,
          },
        );
        requireReply(
          result['template_id'] == id &&
              result['draft_version_id'] is String &&
              result['body'] == msg,
        );
        draft = result;
        key = settingsKey();
      }
      final samples = {
        'business_name': u.brand,
        'guest_name': 'Amina',
        'pass_code': 'MFANO123',
        'pass_duration': u.l('12 hours', 'Saa 12'),
        'plan_name': 'Wi-Fi',
        'price_amount': '500',
        'currency': 'TZS',
        'site_name': u.l('Sample location', 'Eneo la mfano'),
        'support_phone': '07XX XXX XXX',
      };
      final result = await repo.previewTemplate(
        templateId: id,
        variables: {
          for (final k in settingStrings(draft!['allowed_variables']))
            if (samples.containsKey(k)) k: samples[k]!,
        },
      );
      requireReply(
        result['sent'] == false &&
            result['version_id'] == draft!['draft_version_id'] &&
            result['rendered_body'] is String,
      );
      preview = result;
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> publish(SettingsLayout u) async {
    if (busy ||
        !await u.confirm(
          u.l('Publish this message?', 'Chapisha ujumbe huu?'),
          u.l(
            'Only future messages will change.',
            'Ujumbe mpya pekee ndio utabadilika.',
          ),
          icon: Icons.sms_outlined,
        ) ||
        !mounted) {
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
            draftVersionId: draft!['draft_version_id'] as String,
            idempotencyKey: key,
          );
      requireReply(
        result['template_id'] == id &&
            result['published_version_number'] is int &&
            result['draft_version_id'] == null &&
            (result['published_version_number'] as int) >
                ((widget.template['published_version_number'] as int?) ?? 0),
      );
      published = true;
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final icon = channel == 'SMS'
        ? Icons.sms_outlined
        : Icons.mail_outline_rounded;
    final versions = u.l('Version history', 'Matoleo ya awali');
    void history() => u.open(
      TemplateVersionsPage(templateId: id, name: name, channel: channel),
    );
    void close() => Navigator.pop(context);
    void edit() => setState(() {
      preview = null;
      error = null;
    });
    if (preview != null) {
      return PopScope(
        canPop: !busy,
        child: u.page(
          u.l('Message preview', 'Hakiki ujumbe'),
          [
            if (error != null) u.warning(error),
            u.h(name),
            u.gap(11),
            u.box(
              u.col([
                u.lane([
                  u.disc(icon),
                  u.sp(12),
                  Expanded(child: u.txt(u.brand, 17, u.ink, heavy)),
                ]),
                u.gap(20),
                if (preview!['rendered_subject'] case String s)
                  u.txt(s, 16, u.ink, bold),
                u.box(
                  u.txt(preview!['rendered_body'] as String, 16, u.ink, reg),
                  fill: u.mint,
                  shadow: false,
                ),
              ]),
            ),
            u.gap(18),
            if (published)
              u.banner(Icons.check_rounded, u.live, name)
            else
              u.note(
                Icons.info_outline_rounded,
                u.l('No message has been sent.', 'Hakuna ujumbe uliotumwa.'),
              ),
          ],
          onBack: published ? close : edit,
          actions: [
            u.primary(
              published ? versions : u.publish,
              ic: Icons.check_rounded,
              loading: busy,
              onPressed: busy
                  ? null
                  : published
                  ? history
                  : () => publish(u),
            ),
            if (!published)
              u.secondary(
                u.l('Edit draft', 'Hariri rasimu'),
                onPressed: busy ? null : edit,
              ),
          ],
        ),
      );
    }
    final isDraft =
        draft != null || widget.template['draft_version_id'] != null;
    return PopScope(
      canPop: !busy,
      child: u.page(
        u.l('Edit message', 'Hariri ujumbe'),
        [
          if (error != null) u.warning(error),
          u.summary(
            icon,
            name,
            '$channel · ${u.brand}',
            state: isDraft ? u.draft : u.live,
            level: isDraft ? 1 : 0,
          ),
          u.gap(24),
          if (channel == 'EMAIL')
            u.field(
              u.l('Subject', 'Kichwa'),
              subject,
              limit: 180,
              enabled: !busy,
            ),
          u.h(u.l('Message', 'Ujumbe')),
          u.gap(11),
          TextField(
            controller: body,
            minLines: 5,
            maxLines: null,
            enabled: !busy,
            maxLength: 5000,
            decoration: u.decoration(),
            style: TextStyle(fontSize: 16, color: u.ink),
          ),
          u.gap(20),
          u.group([
            u.tap(
              u.menu(Icons.history_rounded, versions),
              busy ? null : history,
            ),
          ]),
        ],
        actions: [
          u.primary(
            u.l('Save draft', 'Hifadhi rasimu'),
            ic: Icons.save_outlined,
            loading: busy,
            onPressed: busy ? null : () => save(u),
          ),
          u.secondary(u.cancel, onPressed: busy ? null : close),
        ],
      ),
    );
  }
}
