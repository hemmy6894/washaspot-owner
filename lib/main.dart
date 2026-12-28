import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_controller.dart';
import 'app/washaspot_app.dart';
import 'core/data/owner_api_client.dart';
import 'core/data/owner_repositories.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  const apiBaseUrl = String.fromEnvironment(
    'OWNER_API_BASE_URL',
    defaultValue: 'https://washa.baokiswahili.com',
  );
  final repository = ApiOwnerRepository(OwnerApiClient(baseUrl: apiBaseUrl));
  final appController = AppController(preferences);
  try {
    final owner = await repository.restoreSession();
    if (owner != null) {
      appController.signIn(owner);
    }
  } on OwnerRepositoryException catch (error) {
    appController.sessionRestoreErrorMessageKey = error.messageKey;
  }
  runApp(
    createOwnerApp(
      appController: appController,
      authRepository: repository,
      dashboardRepository: repository,
    ),
  );
}
