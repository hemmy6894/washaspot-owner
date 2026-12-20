import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class CreateWiFiPlanPage extends StatefulWidget {
  const CreateWiFiPlanPage({super.key});

  @override
  State<CreateWiFiPlanPage> createState() => _CreateWiFiPlanPageState();
}

class _CreateWiFiPlanPageState extends State<CreateWiFiPlanPage> {
  final _nameController = TextEditingController(text: '24-hour Wi-Fi');
  String _step = 'edit';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isReview = _step == 'review';
    final isPublished = _step == 'published';
    return Scaffold(
      appBar: OwnerAppBar(
        title: isPublished
            ? strings.text('planPublished')
            : isReview
            ? strings.text('reviewWifiPlan')
            : strings.text('createPlan'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: isPublished
                      ? [
                          Text(
                            '${strings.text('siteMikocheni')} · ${_nameController.text}',
                          ),
                          const SizedBox(height: 12),
                          Text(strings.text('planNowAvailable')),
                        ]
                      : isReview
                      ? [
                          Text(
                            '${strings.text('siteMikocheni')} · ${strings.text('voucherOrOnlinePayment')}',
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _nameController.text,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          Text('${strings.text('guestPrice')} · TZS 3,000'),
                          const SizedBox(height: 10),
                          Text(strings.text('startsOnFirstSignIn')),
                          const SizedBox(height: 16),
                          Text(strings.text('expiryNeverPauses')),
                        ]
                      : [
                          Text(
                            strings.text('setGuestPassRules'),
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            strings.text('planName'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(controller: _nameController),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('durationAndSites'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          Card(
                            child: ListTile(
                              title: Text('24 ${strings.text('hours')}'),
                              subtitle: Text(strings.text('siteMikocheni')),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('channelsAndPricing'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${strings.text('voucherOrOnlinePayment')} · TZS 3,000',
                          ),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('expiryRule'),
                            style: theme.textTheme.labelLarge,
                          ),
                          Text(strings.text('expiryNeverPauses')),
                        ],
                ),
              ),
              const Divider(),
              PrimaryButton(
                label: isPublished
                    ? strings.text('viewWifiPlan')
                    : isReview
                    ? strings.text('publishPlan')
                    : strings.text('previewAndPublish'),
                onPressed: () => setState(
                  () => _step = isPublished
                      ? 'edit'
                      : isReview
                      ? 'published'
                      : 'review',
                ),
              ),
              if (!isPublished)
                Center(
                  child: TextButton(
                    onPressed: () =>
                        setState(() => _step = isReview ? 'edit' : 'edit'),
                    child: Text(
                      strings.text(isReview ? 'backToEdit' : 'backToPlans'),
                    ),
                  ),
                ),
              if (isPublished)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: NoticeCard(
                    title: strings.text('planPublished'),
                    message: strings.text('planNowAvailable'),
                    color: theme.colorScheme.primary,
                    surface: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
