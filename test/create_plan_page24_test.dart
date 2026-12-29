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
import 'package:washaspot_owner/features/plans/plan_duration.dart';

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
  bool echoWrites = false;
  final saved = <String, Object?>{};
  final changes = <Map<String, dynamic>>[];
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
    ...saved,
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
          if (echoWrites) {
            saved.addAll(jsonDecode(request.body) as Map<String, dynamic>);
          }
          return _json(plan, 201);
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/v1/owner/plans/created-24') {
          final patch = jsonDecode(request.body) as Map<String, dynamic>;
          changes.add(patch);
          saved.addAll(patch);
          return _json(plan);
        }
        if (request.url.path == '/api/v1/owner/bandwidth-profiles') {
          return _json({
            'data': [],
            'meta': {'current_page': 1, 'last_page': 1},
          });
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

Future<void> _open(
  WidgetTester tester,
  _PlanApi api, {
  String language = 'en',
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
        Provider<BandwidthRepository>.value(value: api.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        home: const CreateWiFiPlanPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label, String count) async {
  final number = find.byKey(const ValueKey('bundle-count'));
  await tester.ensureVisible(number);
  await tester.enterText(number, count);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('bundle-unit')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  for (final (unit, count, seconds, description, name) in const [
    ('Minutes', '15', 900, '15 minutes', '15-minute Wi-Fi'),
    ('Hours', '3', 10800, '3 hours', '3-hour Wi-Fi'),
    ('Days', '7', 604800, '7 days', '7-day Wi-Fi'),
    ('Months', '1', 2592000, '1 month', '1-month Wi-Fi'),
  ]) {
    testWidgets('publish and edit a $unit bundle with exact API durations', (
      tester,
    ) async {
      final api = _PlanApi()..echoWrites = true;
      await _open(tester, api);
      await _choose(tester, unit, count);
      await _tap(tester, 'Preview and publish');
      expect(
        find.text('$description from first successful sign-in'),
        findsOneWidget,
      );
      expect(find.text(name), findsOneWidget);
      await _tap(tester, 'Publish plan');
      expect(api.saved['duration_seconds'], seconds);
      expect(api.saved['site_id'], 'site-001');
      expect(api.saved['name'], name);
      await _tap(tester, 'View Wi-Fi plan');
      expect(
        find.text('$description from first successful sign-in'),
        findsOneWidget,
      );
      await _tap(tester, 'Edit bundle');
      expect(
        tester
            .widget<DropdownButtonFormField<PlanUnit>>(
              find.byKey(const ValueKey('bundle-unit')),
            )
            .initialValue
            ?.name,
        unit.toLowerCase().replaceFirst(RegExp(r's$'), ''),
      );
      await _choose(tester, unit, '${int.parse(count) * 2}');
      await _tap(tester, 'Save bundle');
      expect(api.changes.single['duration_seconds'], seconds * 2);
      expect(
        api.changes.single['name'],
        name.replaceFirst(count, '${int.parse(count) * 2}'),
      );
      expect(api.details, 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'monthly limits protect publishing and keep the custom name in Kiswahili',
    (tester) async {
      final api = _PlanApi()..echoWrites = true;
      await _open(tester, api, language: 'sw', size: const Size(320, 670));
      await tester.enterText(find.byType(TextField).first, 'Sinza Max');
      await _choose(tester, 'Miezi', '13');
      expect(find.textContaining('Mwezi 1 = siku 30'), findsOneWidget);
      expect(find.textContaining('kuanzia 1 hadi 12'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNull,
      );
      expect(api.posts, 0);
      await tester.enterText(find.byKey(const ValueKey('bundle-count')), '1');
      await tester.pumpAndSettle();
      await _tap(tester, 'Hakiki na uchapishe');
      expect(find.text('Sinza Max'), findsOneWidget);
      expect(find.textContaining('Mwezi 1 tangu'), findsOneWidget);
      await _tap(tester, 'Chapisha mpango');
      expect(api.saved['duration_seconds'], 2592000);
      expect(api.saved['name'], 'Sinza Max');
      expect(tester.takeException(), isNull);
    },
  );

  test('exact conversion preserves old durations and checks API bounds', () {
    for (final seconds in [1, 59, 61, 5400, 86400, 2592000, 31536000]) {
      final duration = PlanDuration.fromSeconds(seconds);
      expect(duration.seconds, seconds);
      expect(duration.isValid, isTrue);
    }
    for (final unit in PlanUnit.values) {
      expect(PlanDuration(0, unit).isValid, isFalse);
      expect(PlanDuration(unit.limit, unit).isValid, isTrue);
      expect(PlanDuration(unit.limit + 1, unit).isValid, isFalse);
    }
  });
  testWidgets(
    'changing only the duration replaces the retry key and preserves the custom name',
    (tester) async {
      final api = _PlanApi()
        ..echoWrites = true
        ..failFirst = true;
      await _open(tester, api);
      await tester.enterText(find.byType(TextField).first, 'Sinza Plus');
      await _choose(tester, 'Days', '2');
      await _tap(tester, 'Preview and publish');
      await _tap(tester, 'Publish plan');
      await _tap(tester, 'Back to edit');
      await _choose(tester, 'Months', '2');
      await _tap(tester, 'Preview and publish');
      await _tap(tester, 'Publish plan');
      expect(api.keys.first, isNot(api.keys.last));
      expect(api.saved['duration_seconds'], 5184000);
      await _tap(tester, 'View Wi-Fi plan');
      await _tap(tester, 'Edit bundle');
      await _choose(tester, 'Minutes', '45');
      await _tap(tester, 'Save bundle');
      expect(api.changes.single['duration_seconds'], 2700);
      expect(api.changes.single['name'], 'Sinza Plus');
    },
  );

  test('reopen an existing pass without converting hours to days', () {
    expect(
      PlanDuration.fromSeconds(86400, name: '24-hour pass').unit,
      PlanUnit.hour,
    );
    expect(
      PlanDuration.fromSeconds(86400, name: 'Wi-Fi ya siku 1').unit,
      PlanUnit.day,
    );
    expect(
      PlanDuration.fromSeconds(2592000, name: '30-day Wi-Fi').unit,
      PlanUnit.day,
    );
  });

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
