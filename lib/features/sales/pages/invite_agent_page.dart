import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class InviteAgentPage extends StatefulWidget {
  const InviteAgentPage({super.key});

  @override
  State<InviteAgentPage> createState() => _InviteAgentPageState();
}

class _InviteAgentPageState extends State<InviteAgentPage> {
  final _emailController = TextEditingController(text: 'agent@example.test');
  bool _sent = false;
  bool _mikocheniSelected = true;
  bool _sinzaSelected = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: _sent
            ? strings.text('invitationSent')
            : strings.text('inviteAgent'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _sent
                    ? Text(
                        strings.text('agentPendingAcceptance'),
                        style: theme.textTheme.bodyMedium,
                      )
                    : ListView(
                        children: [
                          Text(
                            strings.text('businessSubscription'),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 17),
                          Text(
                            strings.text('emailAddress'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            strings.text('siteAccess'),
                            style: theme.textTheme.labelLarge,
                          ),
                          CheckboxListTile(
                            value: _mikocheniSelected,
                            onChanged: (value) => setState(
                              () => _mikocheniSelected = value ?? false,
                            ),
                            title: Text(strings.text('siteMikocheni')),
                            contentPadding: EdgeInsets.zero,
                          ),
                          CheckboxListTile(
                            value: _sinzaSelected,
                            onChanged: (value) =>
                                setState(() => _sinzaSelected = value ?? false),
                            title: Text(strings.text('siteSinza')),
                            contentPadding: EdgeInsets.zero,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            strings.text('role'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          Card(
                            child: ListTile(
                              title: Text(strings.text('salesAgentRole')),
                            ),
                          ),
                        ],
                      ),
              ),
              const Divider(),
              PrimaryButton(
                label: _sent
                    ? strings.text('viewAgents')
                    : strings.text('sendInvitation'),
                onPressed: () {
                  if (_sent) {
                    Navigator.of(context).pop();
                  } else if (_emailController.text.trim().isNotEmpty &&
                      (_mikocheniSelected || _sinzaSelected)) {
                    setState(() => _sent = true);
                  }
                },
              ),
              Center(
                child: SecondaryTextButton(
                  label: strings.text(_sent ? 'backToSales' : 'cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
