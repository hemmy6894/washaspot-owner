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
  void refresh() => setState(() {
    templates = null;
  });
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(
      u.messages,
      templates ??= context.read<OwnerSettingsRepository>().fetchTemplates(),
      refresh,
      (rows) {
        final groups = <String, List<Widget>>{};
        for (final t in rows) {
          final email = t['channel'] == 'EMAIL',
              draft = t['draft_version_id'] != null;
          final version = t['published_version_number'];
          (groups[email ? u.l('Email', 'Barua pepe') : 'SMS'] ??= []).add(
            u.item(
              email ? Icons.mail_outline_rounded : Icons.sms_outlined,
              t['name'] as String,
              [u.brand, if (version != null && !draft) 'v$version'].join(' · '),
              status: draft
                  ? u.draft
                  : version != null
                  ? u.live
                  : u.unavailable,
              level: draft ? 1 : 0,
              onTap: () async {
                await u.open(TemplateEditorPage(template: t));
                if (mounted) refresh();
              },
            ),
          );
        }
        return u.page(u.messages, [
          if (rows.isEmpty)
            u.note(
              Icons.chat_bubble_outline,
              u.l('No templates yet', 'Bado hakuna violezo'),
            ),
          for (final group in groups.entries) ...[
            u.h(group.key),
            u.gap(11),
            u.group(group.value),
            u.gap(23),
          ],
        ]);
      },
    );
  }
}
