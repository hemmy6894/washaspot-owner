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
import 'package:washaspot_owner/features/plans/pages/create_wifi_plan_page.dart';
import 'package:washaspot_owner/features/plans/pages/wifi_plan_detail_page.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

class _PlanApi {
  int posts = 0;
  int details = 0;
  bool failFirst = false;
  bool malformed = false;
  bool sitesDenied = false;
  bool sitesEmpty = false;
  final keys = <String>[];

  Map<String, Object?> get plan => {
    'plan_id': malformed ? '' : 'created-24',
    'site_id': 'site-001',
    'site_name': 'Mikocheni',
    'name': '24-hour Wi-Fi',
    'price_amount': 3000,
    'currency': 'TZS',
    'duration_seconds': 86400,
    'enabled': true,
  };

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/owner/sites') {
          if (sitesDenied) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': sitesEmpty
                ? []
                : [
                    {
                      'site_id': 'site-001',
                      'name': 'Mikocheni',
                      'status': 'ACTIVE',
                      'time_zone': 'Africa/Dar_es_Salaam',
                    },
                  ],
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/owner/plans') {
          posts++;
          keys.add(request.headers['idempotency-key'] ?? '');
          if (failFirst && posts == 1) {
            return _json({
              'error': {'code': 'NETWORK_UNAVAILABLE', 'message': 'Retry'},
            }, 503);
          }
          return _json(plan, 201);
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/owner/plans/created-24') {
          details++;
          return _json(plan);
        }
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
}

Future<void> _open(WidgetTester tester, _PlanApi api) async {
  tester.view.physicalSize = const Size(393, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  FlutterSecureStorage.setMockInitialValues({});
  await const FlutterSecureStorage().write(
    key: 'washaspot_owner_access_token',
    value: 'plan-test-token',
  );
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'owner_language': 'en',
    'owner_theme': 'light',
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
        Provider<SiteRepository>.value(value: api.repository),
        Provider<WifiPlanRepository>.value(value: api.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        home: const CreateWiFiPlanPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('20A retry retains key and 20B opens the returned plan', (
    tester,
  ) async {
    final api = _PlanApi()..failFirst = true;
    await _open(tester, api);
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    expect(find.text('Review Wi-Fi plan'), findsOneWidget);
    expect(api.posts, 0);
    await tester.tap(find.text('Publish plan'));
    await tester.pumpAndSettle();
    expect(find.text('Plan published'), findsNothing);
    expect(api.posts, 1);
    await tester.tap(find.text('Back to edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish plan'));
    await tester.pumpAndSettle();
    expect(api.posts, 2);
    expect(api.keys.first, isNotEmpty);
    expect(api.keys.last, api.keys.first);
    expect(find.text('Plan published'), findsOneWidget);
    await tester.tap(find.text('View Wi-Fi plan'));
    await tester.pumpAndSettle();
    expect(find.byType(WiFiPlanDetailPage), findsOneWidget);
    expect(api.details, 1);
    expect(find.textContaining('owner-plan-'), findsNothing);
  });

  testWidgets('20B rejects an incomplete create response', (tester) async {
    final api = _PlanApi()..malformed = true;
    await _open(tester, api);
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish plan'));
    await tester.pumpAndSettle();
    expect(find.text('Plan published'), findsNothing);
    expect(find.text('Review Wi-Fi plan'), findsOneWidget);
    expect(api.posts, 1);
  });

  testWidgets('20 denied site read can retry, empty sites cannot publish', (
    tester,
  ) async {
    final api = _PlanApi()..sitesDenied = true;
    await _open(tester, api);
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    expect(api.posts, 0);
    api.sitesDenied = false;
    api.sitesEmpty = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No locations have been added yet.'), findsOneWidget);
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    expect(api.posts, 0);
  });

  testWidgets('20 edited details receive a fresh publish key', (tester) async {
    final api = _PlanApi()..failFirst = true;
    await _open(tester, api);
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '4,000');
    await tester.tap(find.text('Preview and publish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish plan'));
    await tester.pumpAndSettle();
    expect(api.posts, 2);
    expect(api.keys.last, isNot(api.keys.first));
    expect(find.text('Plan published'), findsNothing);
  });
}
