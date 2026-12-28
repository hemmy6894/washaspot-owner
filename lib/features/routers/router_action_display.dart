import '../../app/app_strings.dart';
import '../../core/data/owner_repositories.dart';

String routerActionLabel(AppStrings strings, String action) =>
    strings.text(switch (action) {
      'REBOOT' => 'actionRebootLabel',
      'SHUTDOWN' => 'actionShutdownLabel',
      'PAUSE_GUEST_WIFI' => 'pauseWifi',
      'RESUME_GUEST_WIFI' => 'resumeGuestWifi',
      _ => 'routerActionUnknown',
    });

String routerActionStatusLabel(
  AppStrings strings,
  RouterActionSnapshot action, {
  bool checked = false,
}) => strings.text(switch (action.status) {
  'CONFIRMED' when action.action == 'REBOOT' => 'verifiedRecovery',
  'CONFIRMED' => 'confirmed',
  'REQUESTED' => 'awaitingVerification',
  'FAILED' => 'actionFailed',
  _ => checked ? 'stillNotVerified' : 'notVerified',
});

String routerActionTime(AppStrings strings, String? raw) {
  if (raw == null || raw.isEmpty) return strings.text('notReported');
  final date = DateTime.tryParse(raw);
  if (date == null) return raw;
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${local.timeZoneName}';
}
