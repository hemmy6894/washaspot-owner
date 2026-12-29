import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';

import 'package:flutter/foundation.dart' show setEquals;

import 'audit_activity_page.dart';

class RolesPermissionsPage extends StatefulWidget {
  const RolesPermissionsPage({super.key});
  @override
  State<RolesPermissionsPage> createState() => _Team();
}

class _Team extends State<RolesPermissionsPage> {
  Future<(List<RecordData>, List<RecordData>)>? data;
  Future<(List<RecordData>, List<RecordData>)> read() async {
    final repo = context.read<OwnerSettingsRepository>();
    final values = await Future.wait([repo.fetchRoles(), repo.fetchMembers()]);
    return (values.first, values.last);
  }

  void refresh() => setState(() {
    data = null;
  });
  Future<void> edit(List<String> options, [RecordData? person]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _Roles(options, person)),
    );
    if (mounted && changed == true) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(u.roles, data ??= read(), refresh, (value) {
      final people = value.$2;
      final codes = value.$1.map((e) => e['code']).whereType<String>().toList();
      final count = people.length;
      return u.page(
        u.roles,
        [
          u.summary(
            Icons.storefront_outlined,
            u.brand,
            u.l('$count team member${count == 1 ? "" : "s"}', 'Watu $count'),
          ),
          u.gap(22),
          u.h(u.l('Team members', 'Wafanyakazi')),
          u.gap(10),
          if (people.isEmpty)
            u.note(Icons.people_outline, u.empty)
          else
            u.group([
              for (final m in people)
                u.item(
                  settingStrings(m['roles']).contains('ACCOUNT_OWNER')
                      ? Icons.manage_accounts_outlined
                      : Icons.person_outline_rounded,
                  m['email'] as String? ?? u.unavailable,
                  settingStrings(m['roles']).map(u.role).join(' · '),
                  status: u.status(m['status'] as String?),
                  level: m['status'] == 'ACTIVE' ? 0 : 1,
                  arrow: m['status'] == 'ACTIVE' && u.canManage,
                  onTap: m['status'] == 'ACTIVE' && u.canManage
                      ? () => edit(codes, m)
                      : null,
                ),
            ]),
          u.gap(16),
          u.group([
            u.link(
              Icons.history_rounded,
              u.activity,
              const AuditActivityPage(),
            ),
          ]),
        ],
        actions: [
          if (u.canManage)
            u.primary(
              u.l('Invite a member', 'Alika mfanyakazi'),
              ic: Icons.person_add_alt_1_rounded,
              onPressed: codes.isEmpty ? null : () => edit(codes),
            ),
        ],
      );
    });
  }
}

class _Roles extends StatefulWidget {
  const _Roles(this.options, this.person);
  final List<String> options;
  final RecordData? person;
  @override
  State<_Roles> createState() => _Edit();
}

class _Edit extends State<_Roles> {
  late final email = TextEditingController(
    text: widget.person?['email'] as String?,
  );
  late final before = settingStrings(widget.person?['roles']).toSet();
  late final selected = {...before};
  bool busy = false, done = false;
  Object? error;
  String? previous;
  String key = settingsKey();
  bool get invite => widget.person == null;
  @override
  void initState() {
    super.initState();
    email.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> review(SettingsLayout u) async {
    final address = email.text.trim().toLowerCase();
    String labels(Set<String> codes) => codes.map(u.role).join(' · ');
    final added = selected.difference(before),
        removed = before.difference(selected);
    if (busy || selected.isEmpty) return;
    final ok = await u.confirm(
      u.l('Review roles', 'Kagua majukumu'),
      address,
      action: invite ? u.l('Send invitation', 'Tuma mwaliko') : u.save,
      body: [
        u.group([
          if (!invite) u.detail(u.l('Current', 'Sasa'), labels(before)),
          if (added.isNotEmpty)
            u.detail(u.l('Adding', 'Inaongezwa'), labels(added)),
          if (removed.isNotEmpty)
            u.detail(u.l('Removing', 'Inaondolewa'), labels(removed)),
        ]),
      ],
    );
    if (!ok || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = context.read<OwnerSettingsRepository>();
      final roles = selected.toList()..sort();
      final signature = '$address:$roles';
      if (previous != signature) key = settingsKey();
      previous = signature;
      final result = invite
          ? await repo.inviteMember(
              email: address,
              roles: roles,
              idempotencyKey: key,
            )
          : await repo.updateMember(
              memberId: widget.person!['member_id'] as String,
              roles: roles,
            );
      requireReply(
        result['member_id'] is String &&
            setEquals(settingStrings(result['roles']).toSet(), selected) &&
            (invite
                ? result['email'] == address && result['status'] == 'INVITED'
                : result['member_id'] == widget.person!['member_id'] &&
                      result['status'] == 'ACTIVE'),
      );
      done = true;
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final valid =
        selected.isNotEmpty &&
        (invite
            ? RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim())
            : !setEquals(before, selected));
    void back() => Navigator.pop(context, done);
    return PopScope(
      canPop: !busy,
      child: u.page(
        invite
            ? u.l('Invite a member', 'Alika mfanyakazi')
            : u.l('Edit roles', 'Hariri majukumu'),
        [
          if (done) ...[
            u.banner(
              Icons.check_rounded,
              invite
                  ? u.l('Invitation pending', 'Mwaliko unasubiri')
                  : u.l('Roles updated', 'Majukumu yamebadilishwa'),
              email.text,
            ),
            u.gap(15),
          ],
          if (error != null) u.warning(error),
          if (invite)
            u.field(
              u.l('Email', 'Barua pepe'),
              email,
              enabled: !busy && !done,
              keyboardType: TextInputType.emailAddress,
            )
          else
            u.summary(
              Icons.person_outline_rounded,
              widget.person!['name'] as String? ??
                  u.l('Team member', 'Mfanyakazi'),
              email.text,
            ),
          u.gap(23),
          u.h(u.roles),
          u.gap(11),
          u.group([
            for (final code in widget.options)
              if (code != 'ACCOUNT_OWNER' || !invite)
                u.tap(
                  u.choice(
                    switch (code) {
                      'ACCOUNT_OWNER' => Icons.manage_accounts_outlined,
                      'NETWORK_OPERATOR' => Icons.router_outlined,
                      _ => Icons.sell_outlined,
                    },
                    u.role(code),
                    selected.contains(code),
                    multi: true,
                    sub: switch (code) {
                      'ACCOUNT_OWNER' => u.l(
                        'All business settings',
                        'Mipangilio yote ya biashara',
                      ),
                      'NETWORK_OPERATOR' => u.l(
                        'Locations and routers',
                        'Maeneo na ruta',
                      ),
                      _ => u.l('Sales and vouchers', 'Mauzo na vocha'),
                    },
                  ),
                  busy || done || code == 'ACCOUNT_OWNER'
                      ? null
                      : () => setState(() {
                          if (!selected.remove(code)) selected.add(code);
                        }),
                ),
          ]),
        ],
        onBack: back,
        actions: [
          u.primary(
            done
                ? u.l('View team', 'Ona timu')
                : u.l('Review changes', 'Kagua mabadiliko'),
            ic: Icons.check_rounded,
            loading: busy,
            onPressed: done
                ? back
                : valid && !busy
                ? () => review(u)
                : null,
          ),
          if (!done) u.secondary(u.cancel, onPressed: busy ? null : back),
        ],
      ),
    );
  }
}
