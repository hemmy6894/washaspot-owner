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
  int? expanded;

  void refresh() => setState(() {
    data = null;
    expanded = null;
  });

  Future<List<RecordData>> load() async {
    final rows = await context
        .read<OwnerSettingsRepository>()
        .fetchTemplateVersions(widget.templateId);
    for (final row in rows) {
      requireReply(
        (row['template_id'] == null ||
                row['template_id'] == widget.templateId) &&
            row['version_number'] is int &&
            row['body'] is String &&
            const {'DRAFT', 'PUBLISHED', 'ARCHIVED'}.contains(row['status']),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final title = u.l('Version history', 'Matoleo ya awali');
    final sms = widget.channel == 'SMS';
    return u.load(
      title,
      data ??= load(),
      refresh,
      (list) => u.page(title, [
        u.summary(
          sms ? Icons.sms_outlined : Icons.mail_outline_rounded,
          widget.name,
          sms ? 'SMS' : u.l('Email', 'Barua pepe'),
        ),
        u.gap(18),
        if (list.isEmpty)
          u.note(Icons.history_rounded, u.empty)
        else
          u.group([for (final row in list) version(u, row)]),
      ], trailing: u.refreshButton(refresh)),
    );
  }

  Widget version(SettingsLayout u, RecordData row) {
    final number = row['version_number'] as int;
    final open = expanded == number;
    final date = DateTime.tryParse(
      '${row["published_at"] ?? row["created_at"]}',
    )?.toLocal();
    final status = row['status'] as String;
    final label = status == 'ARCHIVED'
        ? (row['published_at'] == null
              ? u.l('Old draft', 'Rasimu ya awali')
              : u.l('Past version', 'Toleo la awali'))
        : u.status(status);
    return u.col([
      u.tap(
        u.pad(
          u.lane([
            Expanded(
              child: u.col([
                u.txt('${u.version} $number', 16, u.ink, bold),
                u.gap(5),
                u.txt(
                  [u.date(date), if (date != null) u.time(date)].join(' · '),
                  13,
                  u.muted,
                ),
              ]),
            ),
            if (status == 'ARCHIVED')
              u.txt(label, 13, u.muted, bold)
            else
              u.badge(label, type: status == 'DRAFT' ? 1 : 0),
            u.sp(4),
            u.ico(
              open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              20,
              u.muted,
            ),
          ]),
          0,
          16,
        ),
        () => setState(() => expanded = open ? null : number),
      ),
      if (open) ...[
        u.box(
          u.col([
            if (row['subject'] case String heading) ...[
              u.txt(heading, 15, u.ink, bold),
              u.gap(8),
            ],
            u.txt(row['body'] as String, 15, u.ink, reg),
          ]),
          fill: u.mint,
          shadow: false,
        ),
        u.gap(14),
      ],
    ]);
  }
}
