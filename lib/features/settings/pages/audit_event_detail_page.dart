import 'package:material_ui/material_ui.dart';

import '../settings_layout.dart';

class AuditEventDetailPage extends StatelessWidget {
  const AuditEventDetailPage({super.key, required this.event});
  final RecordData event;
  static DateTime? dateOf(RecordData e) {
    // Preserve the business wall clock when the phone is in a different zone.
    final local = e['local_time'];
    if (local is String &&
        local.length >= 19 &&
        DateTime.tryParse(local) != null) {
      return DateTime.tryParse('${local.substring(0, 19)}Z');
    }
    return DateTime.tryParse('${e["occurred_at"]}')?.toLocal();
  }

  static String day(SettingsLayout u, RecordData e, DateTime? date) =>
      u.date(date, businessDay: DateTime.tryParse('${e["business_date"]}'));
  static (IconData, String) label(SettingsLayout u, String action) =>
      switch (action) {
        'member.invitation_accepted' => (
          Icons.people_outline_rounded,
          u.l('Invitation accepted', 'Mwaliko umekubaliwa'),
        ),
        'member.invitation_resent' => (
          Icons.mail_outline_rounded,
          u.l('Invitation sent again', 'Mwaliko umetumwa tena'),
        ),
        'owner.auth.signed_in' => (
          Icons.login_rounded,
          u.l('Signed in', 'Ameingia'),
        ),
        'owner.auth.signed_out' => (
          Icons.logout_rounded,
          u.l('Signed out', 'Ametoka'),
        ),
        'owner.auth.mfa_challenge_created' => (
          Icons.lock_outline_rounded,
          u.l('Sign-in code requested', 'Msimbo wa kuingia umeombwa'),
        ),
        'owner.auth.mfa_code_resent' => (
          Icons.lock_outline_rounded,
          u.l('Sign-in code sent again', 'Msimbo wa kuingia umetumwa tena'),
        ),
        'owner.business_registered' => (
          Icons.storefront_outlined,
          u.l('Business registered', 'Biashara imesajiliwa'),
        ),
        'owner_renewal.payment_requested' => (
          Icons.payments_outlined,
          u.l('Renewal requested', 'Ombi la kuongeza muda'),
        ),
        'sales_report.export_requested' => (
          Icons.history_rounded,
          u.l('Report requested', 'Ripoti imeombwa'),
        ),
        'site.created' => (
          Icons.location_on_outlined,
          u.l('Location added', 'Eneo limeongezwa'),
        ),
        'site.updated' => (
          Icons.location_on_outlined,
          u.l('Location updated', 'Eneo limebadilishwa'),
        ),
        'router.registered' => (
          Icons.router_outlined,
          u.l('Router added', 'Ruta imeongezwa'),
        ),
        'router.connection_updated' => (
          Icons.router_outlined,
          u.l('Router connection updated', 'Muunganisho wa ruta umebadilishwa'),
        ),
        'router.onboarding_started' => (
          Icons.router_outlined,
          u.l('Router setup started', 'Usanidi wa ruta umeanza'),
        ),
        'guest.setup_requested' => (
          Icons.wifi_rounded,
          u.l('Guest Wi-Fi setup requested', 'Usanidi wa Wi-Fi umeombwa'),
        ),
        'access_point.registered' => (
          Icons.wifi_rounded,
          u.l('Access point added', 'Kifaa cha Wi-Fi kimeongezwa'),
        ),
        'plan.created' => (
          Icons.wifi_rounded,
          u.l('Bundle created', 'Kifurushi kimeundwa'),
        ),
        'plan.updated' => (
          Icons.wifi_rounded,
          u.l('Bundle updated', 'Kifurushi kimebadilishwa'),
        ),
        'guest_payment_preference.updated' => (
          Icons.payments_outlined,
          u.l('Payment settings updated', 'Mipangilio ya malipo imebadilishwa'),
        ),
        'guest_sale.payment_requested' => (
          Icons.payments_outlined,
          u.l('Guest payment requested', 'Malipo ya mteja yameombwa'),
        ),
        'bandwidth_profile.created' => (
          Icons.wifi_rounded,
          u.l('Speed limit created', 'Kikomo cha kasi kimewekwa'),
        ),
        'bandwidth_profile.updated' => (
          Icons.wifi_rounded,
          u.l('Speed limit updated', 'Kikomo cha kasi kimebadilishwa'),
        ),
        'guest_gateway.connect' => (
          Icons.link_rounded,
          u.l('Account connected', 'Akaunti imeunganishwa'),
        ),
        'guest_gateway.disable' => (
          Icons.pause_circle_outline,
          u.l('Payments paused', 'Malipo yamesitishwa'),
        ),
        'guest_gateway.enable' => (
          Icons.play_circle_outline,
          u.l('Payments enabled', 'Malipo yamewezeshwa'),
        ),
        'guest_gateway.disconnect' => (
          Icons.link_off_rounded,
          u.l('Account disconnected', 'Akaunti imetenganishwa'),
        ),
        'integration.status_read' => (
          Icons.history_rounded,
          u.l('Connection checked', 'Muunganisho umekaguliwa'),
        ),
        'message_template.created' => (
          Icons.sms_outlined,
          u.l('Template created', 'Kiolezo kimeundwa'),
        ),
        'voucher.batch_generation_blocked' => (
          Icons.confirmation_number_outlined,
          u.l('Voucher creation blocked', 'Uundaji wa vocha umezuiwa'),
        ),
        'member.permissions_updated' => (
          Icons.people_outline_rounded,
          u.l('Roles updated', 'Majukumu yamebadilishwa'),
        ),
        'member.invited' => (
          Icons.person_add_outlined,
          u.l('Member invited', 'Mfanyakazi amealikwa'),
        ),
        'voucher.batch_created' ||
        'voucher_batch.created' ||
        'voucher_batch.issued' => (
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
      u.summary(icon, title, '${day(u, event, d)} · ${u.time(d)}'),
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
        for (final entry in {
          'site_ids': u.l('Locations', 'Maeneo'),
          'voucher_batch_ids': u.l('Voucher batches', 'Makundi ya vocha'),
        }.entries)
          if (before[entry.key] is List && after[entry.key] is List)
            u.detail(
              entry.value,
              '${(before[entry.key] as List).length} → ${(after[entry.key] as List).length}',
            ),
        if (before['status'] case String status when status != after['status'])
          u.detail(u.l('Before', 'Awali'), u.status(status)),
        if (after['status'] case String status when status != before['status'])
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
