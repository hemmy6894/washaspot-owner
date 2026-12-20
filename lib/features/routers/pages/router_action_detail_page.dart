import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class RouterActionDetailPage extends StatefulWidget {
  const RouterActionDetailPage({
    super.key,
    required this.requestId,
    required this.action,
    required this.status,
    required this.isVerified,
  });

  final String requestId;
  final String action;
  final String status;
  final bool isVerified;

  @override
  State<RouterActionDetailPage> createState() => _RouterActionDetailPageState();
}

class _RouterActionDetailPageState extends State<RouterActionDetailPage> {
  bool _statusChecked = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('requestDetail')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${strings.text('routerOne')} · ${strings.text('stagingOnly')}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: Text(widget.action),
                      subtitle: Text(widget.requestId),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: Text(strings.text('requestedAt')),
                      trailing: const Text('11:05 EAT'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: Text(strings.text('status')),
                      trailing: Text(widget.status),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!widget.isVerified)
                NoticeCard(
                  title: strings.text(
                    _statusChecked ? 'stillNotVerified' : 'notVerified',
                  ),
                  message: strings.text('shutdownUnverifiedHint'),
                  color: context.ownerColors.warning,
                  surface: context.ownerColors.warningSurface,
                  icon: Icons.warning_amber_rounded,
                ),
              const Spacer(),
              PrimaryButton(
                label: strings.text('checkStatusOnly'),
                onPressed: () => setState(() => _statusChecked = true),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(strings.text('backToActionHistory')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
