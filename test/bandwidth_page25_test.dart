import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/plans/pages/bandwidth_profile_page.dart';

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json'},
);

class _BandwidthApi {
  bool denyProfiles = false;
  bool emptyPlans = false;
  bool failFirstCreate = false;
  bool failHistory = false;
  bool badPreview = false;
  bool secondPlan = false;
  int creates = 0;
  int updates = 0;
  int previews = 0;
  int historyReads = 0;
  int deployments = 0;
  List<Map<String, Object?>> historyItems = [];
  final createKeys = <String>[];

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/owner/bandwidth-profiles' &&
            request.method == 'GET') {
          if (denyProfiles) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': [
              {
                'profile_id': 'profile-001',
                'name': 'Standard',
                'download_kbps': 10000,
                'upload_kbps': 5000,
                'status': 'ACTIVE',
              },
            ],
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }
        if (path == '/api/v1/owner/plans' && request.method == 'GET') {
          return _json({
            'data': emptyPlans
                ? []
                : [
                    {
                      'plan_id': 'plan-001',
                      'site_id': 'site-001',
                      'site_name': 'Mikocheni',
                      'name': '24-hour Wi-Fi',
                      'price_amount': 3000,
                      'currency': 'TZS',
                      'duration_seconds': 86400,
                      'enabled': true,
                    },
                    if (secondPlan)
                      {
                        'plan_id': 'plan-002',
                        'site_id': 'site-002',
                        'site_name': 'Sinza',
                        'name': '48-hour pass',
                        'price_amount': 5000,
                        'currency': 'TZS',
                        'duration_seconds': 172800,
                        'enabled': true,
                      },
                  ],
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }
        if (path == '/api/v1/owner/bandwidth-profiles' &&
            request.method == 'POST') {
          creates++;
          createKeys.add(request.headers['idempotency-key'] ?? '');
          if (failFirstCreate && creates == 1) {
            return _json({
              'error': {'code': 'NETWORK_UNAVAILABLE', 'message': 'Retry'},
            }, 503);
          }
          final body = jsonDecode(request.body) as Map<String, Object?>;
          return _json({
            'profile_id': 'profile-created',
            'name': body['name'],
            'download_kbps': body['download_kbps'],
            'upload_kbps': body['upload_kbps'],
            'status': 'ACTIVE',
          }, 201);
        }
        if (path.startsWith('/api/v1/owner/bandwidth-profiles/') &&
            request.method == 'PATCH') {
          updates++;
          return _json({
            'profile_id': 'profile-001',
            'name': 'Standard',
            'download_kbps': 10000,
            'upload_kbps': 5000,
            'status': 'ACTIVE',
          });
        }
        if (path.endsWith('/bandwidth-applications/impact-preview')) {
          previews++;
          return _json({
            'preview_id': badPreview ? '' : 'preview-001',
            'plan_id': request.url.pathSegments[4],
            'bandwidth_profile_id': creates > 0
                ? 'profile-created'
                : 'profile-001',
            'eligible_router_ids': ['router-001'],
            'conflicts': [],
          });
        }
        if (path.endsWith('/bandwidth-applications') &&
            request.method == 'GET') {
          historyReads++;
          if (failHistory) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': historyItems,
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }
        if (request.method == 'POST') deployments++;
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
}

Future<void> _open(
  WidgetTester tester,
  _BandwidthApi api, {
  String language = 'en',
  String mode = 'light',
  Size size = const Size(393, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  FlutterSecureStorage.setMockInitialValues({});
  await const FlutterSecureStorage().write(
    key: 'washaspot_owner_access_token',
    value: 'bandwidth-test-token',
  );
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'owner_language': language,
    'owner_theme': mode,
  });
  final controller = AppController(await SharedPreferences.getInstance())
    ..signIn(
      const OwnerProfile(
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    )
    ..setSubscriptionStatus('ACTIVE');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: controller),
        Provider<BandwidthRepository>.value(value: api.repository),
        Provider<WifiPlanRepository>.value(value: api.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
        home: const BandwidthProfilePage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('21A uses saved profile and blocks unverified deployment', (
    tester,
  ) async {
    final api = _BandwidthApi();
    await _open(tester, api);
    expect(find.text('Standard'), findsWidgets);
    await tester.tap(find.text('Review deployment'));
    await tester.pumpAndSettle();
    expect(find.text('Standard · Mikocheni'), findsOneWidget);
    expect(find.text('Guest access expiry is unchanged'), findsOneWidget);
    expect(api.previews, 1);
    expect(api.creates, 0);
    expect(api.updates, 0);
    await tester.tap(find.text('Confirm deployment'));
    await tester.pumpAndSettle();
    expect(find.text('Deployment unavailable'), findsOneWidget);
    expect(api.deployments, 0);
    expect(find.text('Bandwidth deployment'), findsNothing);
    await tester.tap(find.text('Back to profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View policy history'));
    await tester.pumpAndSettle();
    expect(find.text('Verification pending'), findsOneWidget);
    expect(api.historyReads, 1);
    await tester.tap(find.text('Check status'));
    await tester.pumpAndSettle();
    expect(api.historyReads, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('21 new profile retry reuses key before review', (tester) async {
    final api = _BandwidthApi()..failFirstCreate = true;
    await _open(tester, api);
    await tester.tap(find.byTooltip('Choose bandwidth profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create new profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Premium');
    await tester.enterText(find.byType(TextField).at(1), '20');
    await tester.enterText(find.byType(TextField).at(2), '10');
    await tester.tap(find.text('Review deployment'));
    await tester.pumpAndSettle();
    expect(find.text('Review deployment'), findsOneWidget);
    expect(api.creates, 1);
    await tester.tap(find.text('Review deployment'));
    await tester.pumpAndSettle();
    expect(api.creates, 2);
    expect(api.createKeys.first, isNotEmpty);
    expect(api.createKeys.last, api.createKeys.first);
    expect(api.previews, 1);
    expect(find.text('Premium · Mikocheni'), findsOneWidget);
  });

  testWidgets('21 denied read retries; empty plans cannot write', (
    tester,
  ) async {
    final api = _BandwidthApi()..denyProfiles = true;
    await _open(tester, api);
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    api.denyProfiles = false;
    api.emptyPlans = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review deployment'));
    await tester.pumpAndSettle();
    expect(
      find.text('Create a Wi-Fi plan before reviewing deployment.'),
      findsWidgets,
    );
    expect(api.creates, 0);
    expect(api.updates, 0);
  });

  testWidgets('21B denied history stays on profile with error', (tester) async {
    final api = _BandwidthApi()..failHistory = true;
    await _open(
      tester,
      api,
      language: 'sw',
      mode: 'dark',
      size: const Size(320, 568),
    );
    await tester.tap(find.text('Tazama historia ya sera'));
    await tester.pumpAndSettle();
    expect(find.text('Utekelezaji wa kasi'), findsNothing);
    expect(api.historyReads, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('21 chooses the intended plan before impact preview', (
    tester,
  ) async {
    final api = _BandwidthApi()..secondPlan = true;
    await _open(tester, api);
    await tester.tap(find.text('Review impact'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('48-hour pass'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review deployment'));
    await tester.pumpAndSettle();
    expect(find.text('Standard · Sinza'), findsOneWidget);
    expect(api.previews, 1);
    expect(api.creates, 0);
  });

  testWidgets('21A requires a matching saved impact preview', (tester) async {
    final api = _BandwidthApi()..badPreview = true;
    await _open(tester, api);
    await tester.tap(find.text('Review deployment'));
    await tester.pumpAndSettle();
    expect(find.text('Bandwidth profile'), findsOneWidget);
    expect(find.text('Review deployment'), findsOneWidget);
    expect(
      find.text('WashaSpot returned an unexpected response.'),
      findsOneWidget,
    );
    expect(api.deployments, 0);
  });

  testWidgets('21B displays confirmed and failed API history as reported', (
    tester,
  ) async {
    final api = _BandwidthApi()
      ..historyItems = [
        {
          'application_id': 'application-001',
          'status': 'CONFIRMED',
          'completed_at': '2026-12-20T09:20:00+03:00',
        },
      ];
    await _open(tester, api);
    await tester.tap(find.text('View policy history'));
    await tester.pumpAndSettle();
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Verification pending'), findsNothing);
    await tester.tap(find.text('Back to profile'));
    await tester.pumpAndSettle();
    api.historyItems = [
      {
        'application_id': 'application-002',
        'status': 'FAILED',
        'completed_at': '2026-12-20T09:25:00+03:00',
      },
    ];
    await tester.tap(find.text('View policy history'));
    await tester.pumpAndSettle();
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Verified'), findsNothing);
  });
}
