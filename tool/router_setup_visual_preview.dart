import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sites/pages/connect_router_page.dart';

// Local PDF comparison fixture. Production starts at lib/main.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final params = Uri.base.queryParameters;
  final state = params['state'] ?? '08';
  final theme = params['theme'] ?? 'light';
  final language = params['language'] ?? 'en';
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
  final repository = _RouterVisualFixture(state);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: controller),
        Provider<RouterSetupRepository>.value(value: repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
        home: ConnectRouterPage(
          siteName: 'Mikocheni',
          siteId: 'fixture-site-mikocheni',
          existingRouterId: state == '08' ? null : 'fixture-router-04',
          existingRouterName: state == '08' ? null : 'Router 04',
        ),
      ),
    ),
  );
}

class _RouterVisualFixture extends FixtureOwnerRepository {
  const _RouterVisualFixture(this.state);

  final String state;

  @override
  Future<RouterConnection> fetchRouterConnection(String routerId) async =>
      RouterConnection(
        routerId: routerId,
        configured: false,
        serialNumber: 'TEST-ROUTER-04',
        serverPublicKey: 'TU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU0=',
        endpointHost: 'router.example.test',
        endpointPort: 51820,
        serverIp: '10.77.0.1',
      );

  @override
  Future<List<RouterVerification>> fetchCurrentVerifications(
    String routerId,
  ) async {
    RouterVerification check(String kind, String status) => RouterVerification(
      verificationId: 'fixture-$kind',
      kind: kind,
      status: status,
      safeSummary: 'Visual fixture only.',
    );
    return switch (state) {
      '09' => [check('PRIVATE_REACHABILITY', 'PASSED')],
      '09B' => [
        check('PRIVATE_REACHABILITY', 'PASSED'),
        check('GUEST_SIGN_IN', 'PENDING'),
      ],
      '09A' => [
        check('PRIVATE_REACHABILITY', 'PASSED'),
        check('GUEST_SIGN_IN', 'PASSED'),
        check('ACCOUNTING', 'FAILED'),
      ],
      '33' => [
        check('PRIVATE_REACHABILITY', 'PASSED'),
        check('GUEST_SIGN_IN', 'PASSED'),
        check('ACCOUNTING', 'PASSED'),
      ],
      _ => const [],
    };
  }
}
