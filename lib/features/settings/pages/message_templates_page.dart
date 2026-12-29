import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';
import 'template_editor_page.dart';

class MessageTemplatesPage extends StatefulWidget {
  const MessageTemplatesPage({super.key});
  @override
  State<MessageTemplatesPage> createState() => _Templates();
}

class _Templates extends State<MessageTemplatesPage> {
  Future<List<RecordData>>? templates;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void refresh() => setState(() => templates = null);

  Future<void> edit(SettingsLayout u, [RecordData? template]) async {
    await u.open(TemplateEditorPage(template: template));
    if (mounted) refresh();
  }

  Future<List<RecordData>> read() async {
    final rows = await context.read<OwnerSettingsRepository>().fetchTemplates();
    for (final t in rows) {
      requireReply(
        t['template_id'] is String &&
            (t['template_id'] as String).isNotEmpty &&
            t['name'] is String &&
            t['body'] is String &&
            (t['channel'] == 'SMS' || t['channel'] == 'EMAIL') &&
            (t['subject'] == null || t['subject'] is String) &&
            (t['draft_version_id'] == null ||
                t['draft_version_id'] is String) &&
            (t['published_version_number'] == null ||
                t['published_version_number'] is int),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(u.messages, templates ??= read(), refresh, (rows) {
      final groups = <String, List<Widget>>{};
      final query = search.text.trim().toLowerCase();
      for (final t in rows) {
        final email = t['channel'] == 'EMAIL';
        final channel = email ? u.l('Email', 'Barua pepe') : 'SMS';
        final name = t['name'] as String;
        final draft = t['draft_version_id'] != null;
        final version = t['published_version_number'];
        final status = draft
            ? u.draft
            : version != null
            ? u.live
            : u.unavailable;
        if (![
          name,
          channel,
          status,
          t['subject'],
        ].whereType<String>().any((v) => v.toLowerCase().contains(query))) {
          continue;
        }
        (groups[channel] ??= []).add(
          u.tap(
            u.pad(
              u.lane([
                u.disc(
                  email ? Icons.mail_outline_rounded : Icons.sms_outlined,
                  d: 40,
                ),
                u.sp(12),
                Expanded(
                  child: u.col([
                    u.txt(name, 16, u.ink, bold),
                    u.gap(6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        u.badge(status, type: draft || version == null ? 1 : 0),
                        if (version != null)
                          u.txt(
                            draft ? '${u.live} · v$version' : 'v$version',
                            13,
                            u.muted,
                          ),
                      ],
                    ),
                  ]),
                ),
                u.ico(Icons.chevron_right_rounded, 20, u.muted),
              ]),
              0,
              15,
            ),
            () => edit(u, t),
          ),
        );
      }
      return u.page(
        u.messages,
        [
          if (rows.isEmpty)
            u.banner(
              Icons.chat_bubble_outline,
              u.l('No templates yet', 'Bado hakuna violezo'),
              u.l(
                'Create an SMS or email draft.',
                'Andika rasimu ya SMS au barua pepe.',
              ),
            )
          else ...[
            u.searchBox(
              search,
              u.l('Search templates', 'Tafuta violezo'),
              () => setState(() {}),
            ),
            u.gap(20),
            if (groups.isEmpty)
              u.note(
                Icons.search_off_rounded,
                u.l('No matching templates', 'Hakuna kiolezo kilichopatikana'),
              ),
            for (final group in groups.entries) ...[
              u.h(group.key),
              u.gap(10),
              u.group(group.value),
              u.gap(22),
            ],
          ],
        ],
        trailing: u.refreshButton(refresh),
        actions: [
          if (u.canManage)
            u.primary(
              u.l('New template', 'Kiolezo kipya'),
              ic: Icons.add_rounded,
              onPressed: () => edit(u),
            ),
        ],
      );
    });
  }
}
