import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import 'audit_activity_page.dart';

class RolesPermissionsPage extends StatefulWidget {
  const RolesPermissionsPage({super.key});
  @override
  State<RolesPermissionsPage> createState() => _RolesPermissionsPageState();
}

class _RolesPermissionsPageState extends State<RolesPermissionsPage> {
  late Future<(List<Map<String, Object?>>, List<Map<String, Object?>>)> _data;
  Map<String, Object?>? _member;
  bool _updated = false;
  bool _busy = false;
  String? _error;
  String? _invitationNotice;
  final Set<String> _selectedRoles = {};

  @override
  void initState() { super.initState(); _load(); }
  void _load() {
    final repository = context.read<OwnerSettingsRepository>();
    _data = Future.wait([repository.fetchRoles(), repository.fetchMembers()]).then((result) => (result[0], result[1]));
  }

  String _roleName(String code, AppStrings strings) => switch (code) {
    'ACCOUNT_OWNER' => strings.text('accountOwner'),
    'NETWORK_OPERATOR' => strings.text('networkOperator'),
    'SALES_AGENT' => strings.text('salesAgentRole'),
    _ => code,
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(appBar: OwnerAppBar(title: strings.text('rolesPermissions')), body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 18), child: FutureBuilder<(List<Map<String, Object?>>, List<Map<String, Object?>>)>(future: _data, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError || snapshot.data == null) return Center(child: Text(strings.text('rolesLoadFailed')));
      final roles = snapshot.data!.$1;
      final members = snapshot.data!.$2;
      _member ??= members.where((item) => item['status'] == 'ACTIVE').firstOrNull;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: ListView(children: [
          Text(strings.text('scopeAccessByRole'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          for (final role in roles) Card(child: ListTile(title: Text(_roleName(role['code']?.toString() ?? '', strings)), subtitle: Text((role['permissions'] as List<Object?>? ?? const []).map((item) => item.toString()).join(' · ')))),
          const SizedBox(height: 10),
          Text(strings.text('staffAssignment'), style: theme.textTheme.titleSmall),
          if (_member != null) Text('${_member!['email']} · ${(_member!['roles'] as List<Object?>? ?? const []).map((code) => _roleName(code.toString(), strings)).join(' · ')}'),
          if (_member == null) Text(strings.text('noMembers')),
          if (_updated) ...[const SizedBox(height: 14), NoticeCard(title: strings.text('permissionsUpdated'), message: strings.text('bothRolesAssigned'), color: theme.colorScheme.primary, surface: theme.colorScheme.surfaceContainerHighest)],
          if (_invitationNotice != null) ...[const SizedBox(height: 14), NoticeCard(title: strings.text('invitationSent'), message: _invitationNotice!, color: theme.colorScheme.primary, surface: theme.colorScheme.surfaceContainerHighest)],
          if (_error != null) Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        ])),
        PrimaryButton(label: _busy ? strings.text('loading') : strings.text(_updated ? 'openAuditLog' : 'reviewChanges'), onPressed: _busy || _member == null ? null : _updated ? () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const AuditActivityPage())) : () => _reviewChanges(strings)),
        OutlinedButton(onPressed: _busy ? null : () => _inviteMember(strings), child: Text(strings.text('inviteTeamMember'))),
        Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text(_updated ? 'backToPeopleControls' : 'backToEdit')))),
      ]);
    }))));
  }

  void _reviewChanges(AppStrings strings) {
    final current = (_member?['roles'] as List<Object?>? ?? const []).map((role) => role.toString()).toSet();
    _selectedRoles..clear()..addAll(current.where((role) => role != 'ACCOUNT_OWNER'));
    showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(strings.text('reviewRoleChanges'), style: Theme.of(context).textTheme.titleLarge),
      for (final role in ['NETWORK_OPERATOR', 'SALES_AGENT']) CheckboxListTile(value: _selectedRoles.contains(role), onChanged: (value) => setSheetState(() { if (value == true) { _selectedRoles.add(role); } else { _selectedRoles.remove(role); } }), title: Text(_roleName(role, strings)), contentPadding: EdgeInsets.zero),
      PrimaryButton(label: _busy ? strings.text('loading') : strings.text('confirmRoles'), onPressed: _busy ? null : () async {
        setState(() { _busy = true; _error = null; });
        try {
          final updated = await context.read<OwnerSettingsRepository>().updateMember(memberId: _member!['member_id'].toString(), roles: _selectedRoles.toList(), status: 'ACTIVE');
          if (mounted) setState(() { _member = updated; _updated = true; });
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
        } catch (_) { if (mounted) setState(() => _error = strings.text('rolesSaveFailed')); }
        finally { if (mounted) setState(() => _busy = false); }
      }),
      Center(child: TextButton(onPressed: () => Navigator.of(sheetContext).pop(), child: Text(strings.text('backToEdit')))),
    ])))));
  }

  void _inviteMember(AppStrings strings) {
    final email = TextEditingController();
    final selectedRoles = <String>{'SALES_AGENT'};
    final invitationSheet = showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.viewInsetsOf(context).bottom + 22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(strings.text('inviteTeamMember'), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: strings.text('emailAddress'))),
      for (final role in ['NETWORK_OPERATOR', 'SALES_AGENT']) CheckboxListTile(value: selectedRoles.contains(role), onChanged: (value) => setSheetState(() { if (value == true) { selectedRoles.add(role); } else { selectedRoles.remove(role); } }), title: Text(_roleName(role, strings)), contentPadding: EdgeInsets.zero),
      PrimaryButton(label: strings.text('sendInvitation'), onPressed: () async {
        if (!email.text.contains('@') || selectedRoles.isEmpty) { setState(() => _error = strings.text('agentFormInvalid')); return; }
        try {
          final result = await context.read<OwnerSettingsRepository>().inviteMember(email: email.text.trim(), roles: selectedRoles.toList());
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          if (mounted && result['status'] == 'INVITED') setState(() => _invitationNotice = '${result['email']} · ${result['status']}');
        } catch (_) { if (mounted) setState(() => _error = strings.text('rolesSaveFailed')); }
      }),
    ])))));
    invitationSheet.whenComplete(email.dispose);
  }
}
