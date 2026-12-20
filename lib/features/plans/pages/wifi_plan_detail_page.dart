import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class WiFiPlanDetailPage extends StatelessWidget {
  const WiFiPlanDetailPage({super.key, required this.planName, required this.duration, required this.price});
  final String planName;
  final String duration;
  final String price;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: planName),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${strings.text('siteMikocheni')} · ${strings.text('published')}'),
              const SizedBox(height: 20),
              Text(strings.text('availability'), style: Theme.of(context).textTheme.labelLarge),
              Text('${strings.text('voucher')} · ${strings.text('standardBandwidth')}'),
              const SizedBox(height: 18),
              Text(strings.text('validity'), style: Theme.of(context).textTheme.labelLarge),
              Text('$duration ${strings.text('fromFirstSignIn')}'),
              const SizedBox(height: 18),
              Text(strings.text('guestPrice'), style: Theme.of(context).textTheme.labelLarge),
              Text(price),
              const Spacer(),
              PrimaryButton(label: strings.text('backToPlans'), onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}
