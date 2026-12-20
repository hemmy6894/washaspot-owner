import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class BandwidthProfilePage extends StatefulWidget {
  const BandwidthProfilePage({super.key});

  @override
  State<BandwidthProfilePage> createState() => _BandwidthProfilePageState();
}

class _BandwidthProfilePageState extends State<BandwidthProfilePage> {
  int _state = 0;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final labels = [strings.text('bandwidthProfile'), strings.text('reviewDeployment'), strings.text('bandwidthStatusHistory')];
    return Scaffold(
      appBar: OwnerAppBar(title: labels[_state]),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: _state == 0
                      ? [Text(strings.text('bandwidthProfileHint')), const SizedBox(height: 18), Text(strings.text('profileName'), style: theme.textTheme.labelLarge), const SizedBox(height: 7), const TextField(decoration: InputDecoration(hintText: 'Standard')), const SizedBox(height: 15), Text(strings.text('downloadUpload'), style: theme.textTheme.labelLarge), const SizedBox(height: 7), const TextField(decoration: InputDecoration(hintText: '10 Mbps / 5 Mbps')), const SizedBox(height: 14), Text(strings.text('reviewImpact'))]
                      : [Text('Standard · ${strings.text('siteMikocheni')}'), const SizedBox(height: 16), Text('10 Mbps down · 5 Mbps up'), const SizedBox(height: 12), NoticeCard(title: _state == 1 ? strings.text('guestExpiryUnchanged') : strings.text('verificationPending'), message: _state == 1 ? strings.text('appliedStatusAfterVerification') : strings.text('noAppliedStatusYet'), color: theme.colorScheme.primary, surface: theme.colorScheme.surfaceContainerHighest), const SizedBox(height: 12), Text('${strings.text('previousUpdate')} · 09:20 EAT: ${strings.text('verifiedOnRouterOne')}')],
                ),
              ),
              PrimaryButton(
                label: _state == 0 ? strings.text('reviewDeployment') : _state == 1 ? strings.text('confirmDeployment') : strings.text('checkStatus'),
                onPressed: () => setState(() => _state = _state == 0 ? 1 : 2),
              ),
              Center(child: TextButton(onPressed: () => _state == 0 ? Navigator.of(context).pop() : setState(() => _state = _state - 1), child: Text(strings.text(_state == 0 ? 'backToPlans' : 'backToProfile')))),
            ],
          ),
        ),
      ),
    );
  }
}
