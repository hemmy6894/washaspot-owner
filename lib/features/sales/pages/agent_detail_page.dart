import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class AgentDetailPage extends StatefulWidget {
  const AgentDetailPage({super.key});

  @override
  State<AgentDetailPage> createState() => _AgentDetailPageState();
}

class _AgentDetailPageState extends State<AgentDetailPage> {
  String _site = 'Mikocheni';
  String _batch = 'Weekday batch';
  bool _suspended = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('agentOne')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$_site · ${_suspended ? strings.text('accessSuspended') : strings.text('activeStatus')}', style: theme.textTheme.bodySmall),
              const SizedBox(height: 17),
              _AssignmentCard(title: strings.text('siteAssignment'), value: _site),
              _AssignmentCard(title: strings.text('voucherAssignment'), value: _batch),
              if (_suspended) ...[
                const SizedBox(height: 10),
                NoticeCard(title: strings.text('accessSuspended'), message: strings.text('salesRecordsRemainAuditable'), color: context.ownerColors.warning, surface: context.ownerColors.warningSurface),
              ],
              const Spacer(),
              PrimaryButton(label: strings.text('reviewAssignments'), onPressed: () => _editAssignments(context, strings)),
              const SizedBox(height: 7),
              OutlinedButton(
                onPressed: _suspended ? null : () => _reviewSuspension(context, strings),
                child: Text(strings.text(_suspended ? 'accessSuspended' : 'reviewSuspension')),
              ),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text('backToSales')))),
            ],
          ),
        ),
      ),
    );
  }

  void _editAssignments(BuildContext context, AppStrings strings) {
    var selectedSite = _site;
    var selectedBatch = _batch;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 3, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.text('reviewAgentAssignments'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 14),
                Text(strings.text('assignedLocations')),
                DropdownButtonFormField<String>(initialValue: selectedSite, isExpanded: true, items: [DropdownMenuItem(value: 'Mikocheni', child: Text(strings.text('siteMikocheni'))), DropdownMenuItem(value: 'Sinza', child: Text(strings.text('siteSinza')))], onChanged: (value) { if (value != null) setSheetState(() => selectedSite = value); }),
                const SizedBox(height: 12),
                Text(strings.text('assignedVoucherBatches')),
                DropdownButtonFormField<String>(initialValue: selectedBatch, isExpanded: true, items: [DropdownMenuItem(value: 'Weekday batch', child: Text(strings.text('weekdayBatch')))], onChanged: (value) { if (value != null) setSheetState(() => selectedBatch = value); }),
                const SizedBox(height: 14),
                PrimaryButton(label: strings.text('saveAssignments'), onPressed: () { setState(() { _site = selectedSite; _batch = selectedBatch; }); Navigator.of(sheetContext).pop(); }),
                Center(child: TextButton(onPressed: () => Navigator.of(sheetContext).pop(), child: Text(strings.text('keepCurrentAssignments')))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _reviewSuspension(BuildContext context, AppStrings strings) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.text('suspendAgentQuestion'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 5),
              Text('${strings.text('agentOne')} · ${strings.text('siteMikocheni')}'),
              const SizedBox(height: 12),
              NoticeCard(title: strings.text('agentLosesAccess'), message: strings.text('salesRecordsRemainAuditable'), color: context.ownerColors.warning, surface: context.ownerColors.warningSurface),
              const SizedBox(height: 12),
              PrimaryButton(label: strings.text('confirmSuspension'), onPressed: () { setState(() => _suspended = true); Navigator.of(sheetContext).pop(); }),
              Center(child: TextButton(onPressed: () => Navigator.of(sheetContext).pop(), child: Text(strings.text('keepAccess')))),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.title, required this.value});
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(child: ListTile(title: Text(title), subtitle: Text(value)));
}
