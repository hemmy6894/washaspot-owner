import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

// Local visual fixture for the approved authentication designs. This entry
// point is not used by the production app or its API configuration.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const theme = String.fromEnvironment('PREVIEW_THEME', defaultValue: 'light');
  const language = String.fromEnvironment('PREVIEW_LANGUAGE', defaultValue: 'en');
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'owner_theme': theme,
    'owner_language': language,
  });
  final preferences = await SharedPreferences.getInstance();
  runApp(
    createOwnerApp(
      appController: AppController(preferences),
      fixtureRepository: const FixtureOwnerRepository(),
    ),
  );
}
