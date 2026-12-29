import 'package:material_ui/material_ui.dart';

import '../settings_layout.dart';

class AuditEventDetailPage extends StatelessWidget {
  const AuditEventDetailPage({super.key, required this.event});
  final RecordData event;
  static DateTime? dateOf(RecordData e) =>
      DateTime.tryParse('${e["occurred_at"]}')?.toLocal();
  static (IconData, String) label(SettingsLayout u, String action) =>
      switch (action) {
        'member.permissions_updated' => (
          Icons.people_outline_rounded,
          u.l('Roles updated', 'Majukumu yamebadilishwa'),
        ),
        'member.invited' => (
          Icons.person_add_outlined,
          u.l('Member invited', 'Mfanyakazi amealikwa'),
        ),
        'voucher_batch.created' || 'voucher_batch.issued' => (
          Icons.confirmation_number_outlined,
          u.l('Voucher batch created', 'Kundi la vocha limeundwa'),
        ),
        'site.branding_published' => (
          Icons.palette_outlined,
          u.l('Branding published', 'Mwonekano umechapishwa'),
        ),
        'site.branding_draft_saved' => (
          Icons.palette_outlined,
          u.l('Branding draft saved', 'Rasimu imehifadhiwa'),
        ),
        'message_template.published' => (
          Icons.sms_outlined,
          u.l('Message published', 'Ujumbe umechapishwa'),
        ),
        'message_template.draft_saved' => (
          Icons.sms_outlined,
          u.l('Message draft saved', 'Rasimu imehifadhiwa'),
        ),
        'agent.assignments_updated' => (
          Icons.people_outline_rounded,
          u.l('Agent assignments updated', 'Majukumu ya wakala yamebadilishwa'),
        ),
        _ => (
          Icons.history_rounded,
          action.isEmpty
              ? u.unavailable
              : action[0].toUpperCase() +
                    action.substring(1).replaceAll(RegExp(r'[_.]'), ' '),
        ),
      };
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final (icon, title) = label(u, event['action'] as String? ?? '');
    final d = dateOf(event);
    final before = event['safe_before'] is Map
        ? event['safe_before'] as Map
        : const {};
    final after = event['safe_after'] is Map
        ? event['safe_after'] as Map
        : const {};
    final old = settingStrings(before['roles']).toSet(),
        now = settingStrings(after['roles']).toSet();
    return u.page(u.l('Activity details', 'Taarifa za shughuli'), [
      u.summary(icon, title, '${u.date(d)} · ${u.time(d)}'),
      u.gap(18),
      u.group([
        u.detail(
          u.l('Changed by', 'Aliyebadilisha'),
          event['actor_email'] as String? ?? u.unavailable,
        ),
        if (event['member_name'] case String name)
          u.detail(u.l('Team member', 'Mfanyakazi'), name),
        for (final role in now.difference(old))
          u.detail(u.l('Added role', 'Jukumu jipya'), u.role(role)),
        for (final role in old.difference(now))
          u.detail(u.l('Removed role', 'Jukumu lililoondolewa'), u.role(role)),
        if (before['status'] case String status)
          u.detail(u.l('Before', 'Awali'), u.status(status)),
        if (after['status'] case String status)
          u.detail(u.l('After', 'Baadaye'), u.status(status)),
        if (after['version'] case int number) u.detail(u.version, 'v$number'),
      ]),
      u.gap(18),
      u.note(
        Icons.lock_outline_rounded,
        u.l('This record is read-only.', 'Taarifa hizi haziwezi kubadilishwa.'),
      ),
    ]);
  }
}
