import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';

import 'audit_event_detail_page.dart';

class AuditActivityPage extends StatefulWidget {
  const AuditActivityPage({super.key});
  @override
  State<AuditActivityPage> createState() => _Activity();
}

class _Activity extends State<AuditActivityPage> {
  Future<List<RecordData>>? data;
  String filter = '';
  void refresh() => setState(() {
    filter = '';
    data = null;
  });
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(
      u.activity,
      data ??= context.read<OwnerSettingsRepository>().fetchAuditEvents(),
      refresh,
      (events) {
        final options = {'': u.l('All actions', 'Vitendo vyote')};
        final days = <String, List<Widget>>{};
        for (final e in events) {
          final action = e['action'] as String? ?? '';
          if (action.isEmpty) continue;
          final (icon, title) = AuditEventDetailPage.label(u, action);
          options[action] = title;
          if (filter.isNotEmpty && action != filter) continue;
          final d = AuditEventDetailPage.dateOf(e);
          (days[u.date(d)] ??= []).add(
            u.item(
              icon,
              title,
              [
                e['member_name'] ?? e['actor_email'],
                u.time(d),
              ].whereType<String>().join(' · '),
              onTap: () => u.open(AuditEventDetailPage(event: e)),
            ),
          );
        }
        return u.page(u.activity, [
          u.dropdown(
            u.l('Action', 'Kitendo'),
            filter,
            options,
            (v) => setState(() => filter = v ?? ''),
          ),
          if (days.isEmpty) u.note(Icons.history_rounded, u.empty),
          for (final day in days.entries) ...[
            u.h(day.key),
            u.gap(11),
            u.group(day.value),
            u.gap(22),
          ],
        ]);
      },
    );
  }
}
