import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';

class TemplateVersionsPage extends StatefulWidget {
  const TemplateVersionsPage({
    super.key,
    required this.templateId,
    required this.name,
    required this.channel,
  });
  final String templateId, name, channel;
  @override
  State<TemplateVersionsPage> createState() => _Versions();
}

class _Versions extends State<TemplateVersionsPage> {
  Future<List<RecordData>>? data;
  Future<List<RecordData>> load() => context
      .read<OwnerSettingsRepository>()
      .fetchTemplateVersions(widget.templateId);
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final title = u.l('Version history', 'Matoleo ya awali');
    return u.load(
      title,
      data ??= load(),
      () => setState(() {
        data = null;
      }),
      (list) {
        final items = <Widget>[];
        for (final t in list) {
          final date = DateTime.tryParse('${t["created_at"]}')?.toLocal();
          items.add(
            u.item(
              Icons.history_rounded,
              '${u.version} ${t["version_number"]}',
              '${u.date(date)} · ${u.time(date)}',
              status: t['status'] == 'ARCHIVED'
                  ? null
                  : u.status(t['status'] as String?),
              level: t['status'] == 'DRAFT' ? 1 : 0,
              arrow: false,
            ),
          );
        }
        return u.page(title, [
          u.summary(
            Icons.chat_bubble_outline_rounded,
            widget.name,
            '${widget.channel} · ${u.brand}',
          ),
          u.gap(20),
          if (items.isEmpty)
            u.note(Icons.history_rounded, u.empty)
          else
            u.group(items),
        ]);
      },
    );
  }
}
