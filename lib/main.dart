import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_controller.dart';
import 'app/washaspot_app.dart';
import 'core/data/owner_repositories.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    createOwnerApp(
      appController: AppController(preferences),
      fixtureRepository: const FixtureOwnerRepository(),
    ),
  );
}
