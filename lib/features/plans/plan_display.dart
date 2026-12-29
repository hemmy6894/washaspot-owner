import '../../app/app_strings.dart';
import '../../core/data/owner_repositories.dart';
import 'plan_duration.dart';

String voucherBatchReference(String batchId) {
  if (batchId.length != 36) return batchId;
  // The leading bytes of time-ordered UUIDs repeat across nearby batches.
  return 'VB-${batchId.substring(28).toUpperCase()}';
}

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
  final duration = PlanDuration.fromSeconds(
    plan.durationSeconds,
    name: plan.name,
  ).label(strings);
  return '$duration ${strings.text('fromFirstSignIn')}';
}

String withPlanDuration(
  AppStrings strings,
  OwnerWifiPlan plan,
  String summary,
) {
  final duration = PlanDuration.fromSeconds(
    plan.durationSeconds,
    name: plan.name,
  );
  if (!duration.isValid || duration.matchesName(plan.name)) return summary;
  return '${duration.label(strings)} · $summary';
}
