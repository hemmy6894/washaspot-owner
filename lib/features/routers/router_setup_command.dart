import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_strings.dart';

/// Keep Laravel's signed-in setup response intact, including its two distinct
/// tokens when guest Wi-Fi is selected. Never save the command to preferences.
String routerSetupCommand(String command, {required bool includeSsl}) {
  if (!includeSsl) return command;
  // Compile version-specific properties only on a router that supports them.
  // Preserve existing service trust and always verify both HTTPS downloads.
  const trust =
      r':local wsModern true; :local wsStore; '
      r':do { :local wsRead [:parse ":return [/certificate/settings/get builtin-trust-store]"]; '
      r':set wsStore [$wsRead] } on-error={ :set wsModern false }; '
      r':if ($wsModern) do={ '
      r':if ([:tostr $wsStore]="default") do={ '
      r':local wsDefaults [:parse ":return [/certificate/settings/get current-defaults]"]; :set wsStore [$wsDefaults] }; '
      r':local wsFetch false; :foreach wsService in=$wsStore do={ '
      r':if ($wsService="fetch" || $wsService="all") do={ :set wsFetch true } }; '
      r':if (!$wsFetch) do={ '
      r':if ([:tostr $wsStore]="untrusted") do={ :set wsStore [:toarray ""] }; '
      r':local wsSet [:parse "/certificate/settings/set builtin-trust-store=\$1"]; '
      r'$wsSet ($wsStore,"fetch") } '
      r'} else={ :local wsLegacy [:parse "/certificate/settings/set builtin-trust-anchors=trusted"]; '
      r'$wsLegacy };';
  return '{ $trust $command }';
}

Future<void> copyRouterCommand(BuildContext context, String command) async {
  var message = 'routerCommandCopied';
  try {
    await Clipboard.setData(ClipboardData(text: command));
  } on PlatformException {
    message = 'routerCommandCopyFailed';
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppStrings.read(context).text(message))),
  );
}
