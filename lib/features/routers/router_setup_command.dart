import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_strings.dart';

/// Keep Laravel's signed-in setup response intact, including its two distinct
/// tokens when guest Wi-Fi is selected. Never save the command to preferences.
String routerSetupCommand(String command, {required bool includeSsl}) {
  if (!includeSsl) return command;
  // This is the RouterOS 7.19 setting. A failure stops the block before fetch.
  return '{ /certificate/settings/set builtin-trust-anchors=trusted; $command }';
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
