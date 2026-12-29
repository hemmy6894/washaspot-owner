import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/pages/router_detail_page.dart';

// Synthetic, read-only visual fixture. Production starts at lib/main.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await routerPreview(Uri.base.queryParameters));
}

Future<Widget> routerPreview(Map<String, String> params) async {
  final state = params['state'] ?? 'normal';
  final guestFixture = state == 'guest' || state == 'guestReady';
  final theme = params['theme'] ?? 'light';
  final language = params['language'] ?? 'en';
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString('owner_language', language);
  await preferences.setString('owner_theme', theme);
  final controller = AppController(preferences)
    ..signIn(
      const OwnerProfile(
        ownerId: 'fixture-owner',
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    )
    ..setSubscriptionStatus('ACTIVE');
  const storage = FlutterSecureStorage();
  await storage.write(
    key: 'washaspot_owner_access_token',
    value: 'visual-fixture-token',
  );
  final now = DateTime.now().toUtc();
  final lastSeen = state == 'unreachable'
      ? now.subtract(const Duration(minutes: 18))
      : now.subtract(const Duration(minutes: 1));
  final actionTime = now.subtract(const Duration(minutes: 4));
  final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://fixture.test',
      secureStorage: storage,
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' &&
            path.endsWith('/routers/fixture-router')) {
          return _json({
            'router_id': 'fixture-router',
            'site_id': 'fixture-site-mikocheni',
            'display_name': guestFixture ? 'NJ 01' : 'Router 01',
            'private_reachability': state == 'unreachable'
                ? 'UNREACHABLE'
                : 'REACHABLE',
            'guest_readiness': state == 'unreachable' || state == 'guest'
                ? 'NOT_VERIFIED'
                : 'READY',
            'last_seen_at': lastSeen.toIso8601String(),
          });
        }
        if (request.method == 'GET' &&
            path.endsWith('/routers/fixture-router/onboarding')) {
          return _json({
            'router_id': 'fixture-router',
            'guest_setup_available': true,
            'guest_verified': guestFixture,
            'connection_configured': true,
          });
        }
        if (request.method == 'GET' &&
            path.endsWith('/routers/fixture-router/verifications')) {
          return _json({
            'data': [],
            'meta': {'last_page': 1},
          });
        }
        if (request.method == 'GET' &&
            path.endsWith('/routers/fixture-router/actions')) {
          return _json({
            'data': [
              if (state == 'paused')
                {
                  'request_id': 'DEMO-ACT-042',
                  'action': 'PAUSE_GUEST_WIFI',
                  'status': 'CONFIRMED',
                  'safe_summary': 'Pause confirmed by router readback.',
                  'requested_at': actionTime.toIso8601String(),
                  'confirmed_at': actionTime
                      .add(const Duration(seconds: 20))
                      .toIso8601String(),
                },
              if (state == 'reboot')
                {
                  'request_id': 'DEMO-ACT-043',
                  'action': 'REBOOT',
                  'status': 'CONFIRMED',
                  'safe_summary': 'Reboot confirmed by router readback.',
                  'requested_at': actionTime.toIso8601String(),
                  'confirmed_at': actionTime
                      .add(const Duration(seconds: 20))
                      .toIso8601String(),
                },
            ],
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppController>.value(value: controller),
      Provider<AuthRepository>.value(value: repository),
      Provider<RouterSetupRepository>.value(value: repository),
      Provider<RouterActionRepository>.value(value: repository),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: WashaSpotTheme.light(),
      darkTheme: WashaSpotTheme.dark(),
      themeMode: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
      initialRoute: '/router',
      routes: {
        '/': (_) => const Scaffold(body: SizedBox.expand()),
        '/router': (_) => RouterDetailPage(
          router: RouterSummary(
            name: guestFixture ? 'NJ 01' : 'Router 01',
            site: guestFixture ? 'Sinza' : 'Mikocheni',
            siteId: guestFixture ? 'fixture-site-mikocheni' : null,
            minutesSinceReport: 1,
            routerId: 'fixture-router',
          ),
        ),
      },
    ),
  );
}

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json'},
);
