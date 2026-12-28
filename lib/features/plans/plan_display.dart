import '../../app/app_strings.dart';
import '../../core/data/owner_repositories.dart';

String planBandwidthLabel(AppStrings strings, OwnerWifiPlan plan) {
  final name = plan.bandwidthProfileName;
  if (name == null || name.isEmpty) return strings.text('bandwidthNotAssigned');
  if (name == 'Standard') return strings.text('standardBandwidth');
  return name;
}

String planAvailabilityLabel(AppStrings strings, OwnerWifiPlan plan) {
  final channel = !plan.enabled
      ? strings.text('inactiveStatus')
      : plan.accessChannel == 'VOUCHER_ONLY'
      ? strings.text('voucher')
      : strings.text('voucherOrOnlinePayment');
  return '$channel · ${planBandwidthLabel(strings, plan)}';
}

String planValidityLabel(AppStrings strings, OwnerWifiPlan plan) {
  final hours = plan.durationSeconds ~/ 3600;
  final duration = plan.durationSeconds % 3600 == 0
      ? '$hours ${strings.text(hours == 1 ? 'hour' : 'hours')}'
      : '${plan.durationSeconds ~/ 60} ${strings.text('minutes')}';
  return '$duration ${strings.text('fromFirstSignIn')}';
}
