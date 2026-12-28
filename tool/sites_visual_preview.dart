import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

// Local visual fixture only. Production still starts from lib/main.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final theme =
      Uri.base.queryParameters['theme'] ??
      const String.fromEnvironment('PREVIEW_THEME', defaultValue: 'light');
  final language =
      Uri.base.queryParameters['language'] ??
      const String.fromEnvironment('PREVIEW_LANGUAGE', defaultValue: 'en');
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'owner_theme': theme,
    'owner_language': language,
  });
  final controller = AppController(await SharedPreferences.getInstance())
    ..signIn(
      const OwnerProfile(
        ownerId: 'fixture-owner-001',
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    )
    ..setSubscriptionStatus('ACTIVE');
  runApp(
    createOwnerApp(
      appController: controller,
      fixtureRepository: const FixtureOwnerRepository(),
    ),
  );
}
