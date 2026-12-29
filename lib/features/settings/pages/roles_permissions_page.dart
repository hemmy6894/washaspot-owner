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
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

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
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _Roles(options, person)),
    );
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(u.roles, data ??= read(), refresh, (value) {
      final people = value.$2;
      final codes = value.$1.map((e) => e['code']).whereType<String>().toList();
      final count = people.length;
      final query = search.text.trim().toLowerCase();
      final matches = people
          .where(
            (m) =>
                [m['name'], m['email']].whereType<String>().any(
                  (s) => s.toLowerCase().contains(query),
                ) ||
                query.isEmpty,
          )
          .toList();
      bool canEdit(RecordData m) =>
          u.canManage &&
          codes.isNotEmpty &&
          (m['status'] == 'ACTIVE' || m['status'] == 'INVITED');
      return u.page(
        u.roles,
        [
          u.summary(
            Icons.storefront_outlined,
            u.brand,
            u.l('$count team member${count == 1 ? "" : "s"}', 'Watu $count'),
          ),
          u.gap(22),
          if (people.isNotEmpty) ...[
            u.searchBox(
              search,
              u.l('Search name or email', 'Tafuta jina au barua pepe'),
              () => setState(() {}),
            ),
            u.gap(12),
          ],
          if (people.isEmpty)
            u.note(Icons.people_outline, u.empty)
          else if (matches.isEmpty)
            u.note(
              Icons.search_off_rounded,
              u.l('No matching members', 'Hakuna aliyepatikana'),
            )
          else
            u.group([
              for (final m in matches)
                u.tap(
                  u.pad(
                    u.lane([
                      u.disc(
                        settingStrings(m['roles']).contains('ACCOUNT_OWNER')
                            ? Icons.manage_accounts_outlined
                            : Icons.person_outline_rounded,
                        d: 38,
                      ),
                      u.sp(10),
                      Expanded(
                        child: u.col([
                          u.txt(
                            _name(m) ?? m['email'] as String? ?? u.unavailable,
                            15,
                            u.ink,
                            bold,
                          ),
                          if (_name(m) != null && m['email'] is String)
                            u.txt(m['email'] as String, 13, u.muted),
                          u.gap(4),
                          u.txt(
                            settingStrings(m['roles']).map(u.role).join(' · '),
                            13,
                            u.muted,
                          ),
                          u.gap(6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: u.badge(
                              u.status(m['status'] as String?),
                              type: m['status'] == 'ACTIVE' ? 0 : 1,
                            ),
                          ),
                        ]),
                      ),
                      if (canEdit(m))
                        u.ico(Icons.chevron_right_rounded, 20, u.muted),
                    ]),
                    0,
                    13,
                  ),
                  canEdit(m) ? () => edit(codes, m) : null,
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
        trailing: u.refreshButton(refresh),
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

String? _name(RecordData m) {
  final name = (m['name'] as String?)?.trim();
  return name == null || name.isEmpty || name == m['email'] ? null : name;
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
    if (busy || selected.isEmpty || !u.canManage) return;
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
              expectedRoles: before.toList(),
              expectedStatus: widget.person!['status'] as String,
            );
      requireReply(
        result['member_id'] is String &&
            (result['member_id'] as String).trim().isNotEmpty &&
            setEquals(settingStrings(result['roles']).toSet(), selected) &&
            (invite
                ? result['email'] == address && result['status'] == 'INVITED'
                : result['member_id'] == widget.person!['member_id'] &&
                      result['status'] == widget.person!['status']),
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
    final validEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(email.text.trim());
    final valid =
        selected.isNotEmpty &&
        (invite ? validEmail : !setEquals(before, selected));
    final conflict =
        error is OwnerRepositoryException &&
        (error as OwnerRepositoryException).apiCode == 'MEMBER_CHANGED';
    final pending = invite || widget.person?['status'] == 'INVITED';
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
            u.group([
              for (final code in selected)
                u.pad(
                  u.lane([
                    u.ico(Icons.check_rounded, 20, u.ink),
                    u.sp(12),
                    Expanded(child: u.txt(u.role(code), 15, u.ink, bold)),
                  ]),
                  0,
                  14,
                ),
            ]),
            if (pending) ...[
              u.gap(15),
              u.note(
                Icons.mail_outline_rounded,
                u.l(
                  'Access starts when the invitation is accepted.',
                  'Mwalikwa atapata ruhusa akikubali mwaliko.',
                ),
              ),
            ],
          ] else if (conflict)
            u.warning(error)
          else ...[
            if (error != null) u.warning(error),
            if (invite) ...[
              u.field(
                u.l('Email', 'Barua pepe'),
                email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
              ),
              if (email.text.trim().isNotEmpty && !validEmail)
                u.note(
                  Icons.info_outline_rounded,
                  u.l(
                    'Enter a valid email address.',
                    'Weka anwani sahihi ya barua pepe.',
                  ),
                  warn: true,
                ),
            ] else
              u.summary(
                Icons.person_outline_rounded,
                _name(widget.person!) ?? u.l('Team member', 'Mfanyakazi'),
                email.text,
              ),
            u.gap(23),
            u.h(u.roles),
            u.gap(11),
            u.group([
              for (final code in widget.options)
                if (code != 'ACCOUNT_OWNER' || before.contains(code))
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
                          'Locations, routers, bundles and vouchers',
                          'Maeneo, ruta, vifurushi na vocha',
                        ),
                        _ => u.l(
                          'Sales, reports and agents',
                          'Mauzo, ripoti na mawakala',
                        ),
                      },
                    ),
                    busy || code == 'ACCOUNT_OWNER'
                        ? null
                        : () => setState(() {
                            error = null;
                            if (!selected.remove(code)) selected.add(code);
                          }),
                  ),
            ]),
          ],
        ],
        onBack: back,
        actions: [
          u.primary(
            done || conflict
                ? u.l('View team', 'Ona timu')
                : u.l('Review changes', 'Kagua mabadiliko'),
            ic: Icons.check_rounded,
            loading: busy,
            onPressed: done || conflict
                ? back
                : valid && !busy
                ? () => review(u)
                : null,
          ),
          if (!done && !conflict)
            u.secondary(u.cancel, onPressed: busy ? null : back),
        ],
      ),
    );
  }
}
