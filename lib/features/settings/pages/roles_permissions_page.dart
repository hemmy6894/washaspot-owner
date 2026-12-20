import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class RolesPermissionsPage extends StatefulWidget {
  const RolesPermissionsPage({super.key});

  @override
  State<RolesPermissionsPage> createState() => _RolesPermissionsPageState();
}

class _RolesPermissionsPageState extends State<RolesPermissionsPage> {
  bool _updated = false;
  bool _operatorSelected = true;
  bool _salesSelected = true;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('rolesPermissions')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Text(strings.text('scopeAccessByRole'), style: theme.textTheme.bodySmall),
                    const SizedBox(height: 12),
                    _RoleCard(name: strings.text('accountOwner'), description: strings.text('ownerLevelManagement')),
                    _RoleCard(name: strings.text('networkOperator'), description: strings.text('assignedNetworkOperations')),
                    _RoleCard(name: strings.text('salesAgentRole'), description: strings.text('assignedSalesOperations')),
                    const SizedBox(height: 10),
                    Text(strings.text('staffAssignment'), style: theme.textTheme.titleSmall),
                    Text('${strings.text('siteMikocheni')} · ${strings.text('multipleRolesAllowed')}'),
                    if (_updated) ...[
                      const SizedBox(height: 14),
                      NoticeCard(title: strings.text('permissionsUpdated'), message: strings.text('bothRolesAssigned'), color: Theme.of(context).colorScheme.primary, surface: Theme.of(context).colorScheme.surfaceContainerHighest),
                    ],
                  ],
                ),
              ),
              PrimaryButton(label: strings.text(_updated ? 'openAuditLog' : 'reviewChanges'), onPressed: _updated ? () {} : () => _reviewChanges(context, strings)),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text(_updated ? 'backToPeopleControls' : 'backToEdit')))),
            ],
          ),
        ),
      ),
    );
  }

  void _reviewChanges(BuildContext context, AppStrings strings) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.text('reviewRoleChanges'), style: Theme.of(context).textTheme.titleLarge),
                CheckboxListTile(value: _operatorSelected, onChanged: (value) { setSheetState(() => _operatorSelected = value ?? false); setState(() {}); }, title: Text(strings.text('networkOperator')), contentPadding: EdgeInsets.zero),
                CheckboxListTile(value: _salesSelected, onChanged: (value) { setSheetState(() => _salesSelected = value ?? false); setState(() {}); }, title: Text(strings.text('salesAgentRole')), contentPadding: EdgeInsets.zero),
                PrimaryButton(label: strings.text('confirmRoles'), onPressed: () { setState(() => _updated = true); Navigator.of(sheetContext).pop(); }),
                Center(child: TextButton(onPressed: () => Navigator.of(sheetContext).pop(), child: Text(strings.text('backToEdit')))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.name, required this.description});
  final String name;
  final String description;

  @override
  Widget build(BuildContext context) => Card(child: ListTile(title: Text(name), subtitle: Text(description)));
}
