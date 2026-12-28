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
import 'package:washaspot_owner/features/plans/pages/wifi_plan_detail_page.dart';
import 'package:washaspot_owner/features/plans/pages/wifi_plans_page.dart';
import 'package:washaspot_owner/shared/widgets/owner_bottom_navigation.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

class _PlanApi {
  bool denied = false;
  bool empty = false;
  bool detailFails = false;
  bool legacyPayload = false;
  int writes = 0;
  int listReads = 0;
  int detailReads = 0;
  final pages = <String>[];

  Map<String, Object?> plan(String id) => {
    'plan_id': id,
    'site_id': 'site-001',
    'name': id == 'plan-12' ? '12-hour pass' : '24-hour pass',
    'price_amount': 3000,
    'currency': 'TZS',
    'duration_seconds': id == 'plan-12' ? 43200 : 86400,
    'enabled': true,
    'bandwidth_profile_id': legacyPayload ? null : 'profile-001',
    if (!legacyPayload) 'site_name': 'Mikocheni',
    if (!legacyPayload) 'bandwidth_profile_name': 'Standard',
  };

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        if (request.method != 'GET') writes++;
        if (request.url.path == '/api/v1/owner/plans') {
          listReads++;
          pages.add(request.url.queryParameters['page'] ?? '');
          if (denied) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': empty ? [] : [plan('plan-12'), plan('plan-24')],
            'meta': {'current_page': 1, 'last_page': 1, 'per_page': 100},
          });
        }
        if (request.url.path == '/api/v1/owner/plans/plan-12' ||
            request.url.path == '/api/v1/owner/plans/plan-24') {
          detailReads++;
          if (detailFails) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json(
            plan(request.url.path.endsWith('plan-12') ? 'plan-12' : 'plan-24'),
          );
        }
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
}

Future<void> _open(
  WidgetTester tester,
  _PlanApi api, {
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
    value: 'plan-test-token',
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
        Provider<WifiPlanRepository>.value(value: api.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
        home: Scaffold(
          bottomNavigationBar: OwnerBottomNavigation(
            selectedIndex: 2,
            hasAccess: true,
            onDestinationSelected: (_) {},
          ),
          body: const WiFiPlansPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('19 and 19A $language $mode open and Back', (tester) async {
        final api = _PlanApi();
        await _open(tester, api, language: language, mode: mode);
        expect(find.byType(WiFiPlansPage), findsOneWidget);
        expect(find.text('12-hour pass'), findsOneWidget);
        expect(find.text('24-hour pass'), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);
        await tester.tap(find.text('12-hour pass'));
        await tester.pumpAndSettle();
        expect(find.byType(WiFiPlanDetailPage), findsOneWidget);
        expect(find.textContaining('Mikocheni'), findsOneWidget);
        expect(
          find.textContaining(
            language == 'en' ? 'Standard bandwidth' : 'Kasi ya kawaida',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('12'), findsAtLeastNWidgets(1));
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(find.byType(WiFiPlansPage), findsOneWidget);
        expect(api.listReads, 1);
        expect(api.detailReads, 1);
        expect(api.writes, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('19 denied then empty list has retry and no invented plans', (
    tester,
  ) async {
    final api = _PlanApi()..denied = true;
    await _open(tester, api);
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('12-hour pass'), findsNothing);
    api.denied = false;
    api.empty = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No Wi-Fi plans are available yet.'), findsOneWidget);
    expect(api.writes, 0);
  });

  testWidgets(
    '19A denied detail retries, and legacy payload never shows raw IDs',
    (tester) async {
      final api = _PlanApi()..detailFails = true;
      await _open(tester, api);
      await tester.tap(find.text('12-hour pass'));
      await tester.pumpAndSettle();
      expect(
        find.text('You do not have permission to perform this action.'),
        findsOneWidget,
      );
      api.detailFails = false;
      api.legacyPayload = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Location not reported'), findsOneWidget);
      expect(
        find.textContaining('Bandwidth profile not assigned'),
        findsOneWidget,
      );
      expect(find.text('site-001'), findsNothing);
      expect(api.writes, 0);
    },
  );

  testWidgets('19A app bar Back returns to the plans list', (tester) async {
    final api = _PlanApi();
    await _open(tester, api);
    await tester.tap(find.text('12-hour pass'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(WiFiPlansPage), findsOneWidget);
    expect(api.writes, 0);
  });

  testWidgets('19 Kiswahili fits a small phone', (tester) async {
    final api = _PlanApi();
    await _open(tester, api, language: 'sw', size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('12-hour pass'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('plan list fetches all owner pages', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'plan-test-token',
    );
    final pages = <String>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/owner/plans');
          final page = request.url.queryParameters['page']!;
          pages.add(page);
          return _json({
            'data': List.generate(
              page == '1' ? 100 : 1,
              (index) => {
                'plan_id': 'plan-$page-$index',
                'site_id': 'site-001',
                'name': 'Plan $page $index',
                'price_amount': 1000,
                'currency': 'TZS',
                'duration_seconds': 3600,
                'enabled': true,
              },
            ),
            'meta': {
              'current_page': int.parse(page),
              'last_page': 2,
              'per_page': 100,
            },
          });
        }),
      ),
    );
    expect((await repository.fetchPlans()).length, 101);
    expect(pages, ['1', '2']);
  });
}
