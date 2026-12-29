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
  String? period;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void refresh() => setState(() => data = null);

  void changePeriod(String? value) => setState(() {
    period = value;
    filter = '';
    data = null;
  });

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(
      u.activity,
      data ??= context.read<OwnerSettingsRepository>().fetchAuditEvents(
        period: period,
      ),
      refresh,
      (events) {
        final options = {'': u.l('All actions', 'Vitendo vyote')};
        final days = <String, List<Widget>>{};
        final query = search.text.trim().toLowerCase();
        final periods = <String?, String>{
          null: u.l('All dates', 'Tarehe zote'),
          'today': u.today,
          'last_7_days': u.l('Last 7 days', 'Siku 7 zilizopita'),
        };
        for (final e in events) {
          final action = e['action'] as String? ?? '';
          if (action.isEmpty) continue;
          final (icon, title) = AuditEventDetailPage.label(u, action);
          options[action] = title;
          if (filter.isNotEmpty && action != filter) continue;
          if (![
            title,
            e['member_name'],
            e['actor_email'],
          ].whereType<String>().any((v) => v.toLowerCase().contains(query))) {
            continue;
          }
          final d = AuditEventDetailPage.dateOf(e);
          (days[AuditEventDetailPage.day(u, e, d)] ??= []).add(
            u.tap(
              u.menu(
                icon,
                title,
                sub: [
                  e['member_name'] ?? e['actor_email'],
                  u.time(d),
                ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
              ),
              () => u.open(AuditEventDetailPage(event: e)),
            ),
          );
        }
        if (filter.isNotEmpty) {
          options.putIfAbsent(
            filter,
            () => AuditEventDetailPage.label(u, filter).$2,
          );
        }
        return u.page(u.activity, [
          Wrap(
            spacing: 6,
            children: [
              for (final entry in periods.entries)
                ChoiceChip(
                  label: u.txt(
                    entry.value,
                    13,
                    entry.key == period ? white : u.ink,
                    bold,
                  ),
                  showCheckmark: false,
                  selectedColor: deep,
                  backgroundColor: u.surface,
                  selected: entry.key == period,
                  onSelected: (_) {
                    if (period != entry.key) changePeriod(entry.key);
                  },
                ),
            ],
          ),
          u.gap(12),
          u.searchBox(
            search,
            u.l('Search people or actions', 'Tafuta mtu au kitendo'),
            () => setState(() {}),
          ),
          u.gap(16),
          u.dropdown(
            u.l('Action', 'Kitendo'),
            filter,
            options,
            (v) => setState(() => filter = v ?? ''),
          ),
          if (days.isEmpty) ...[
            if (period == null && query.isEmpty && filter.isEmpty)
              u.note(Icons.history_rounded, u.empty)
            else ...[
              u.note(
                Icons.search_off_rounded,
                u.l('No matching activity', 'Hakuna shughuli iliyopatikana'),
              ),
              u.secondary(
                u.l('Clear filters', 'Futa vichujio'),
                onPressed: () {
                  search.clear();
                  changePeriod(null);
                },
              ),
            ],
          ],
          for (final day in days.entries) ...[
            u.h(day.key),
            u.gap(11),
            u.group(day.value),
            u.gap(22),
          ],
        ], trailing: u.refreshButton(refresh));
      },
    );
  }
}
