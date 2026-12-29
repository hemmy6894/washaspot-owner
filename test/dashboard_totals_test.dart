import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

const _owner = OwnerProfile(
  businessName: 'App Test',
  email: 'dashboard@example.test',
  initials: 'AT',
);

const _today = {
  'currency': 'TZS',
  'date': '2026-12-30',
  'time_zone': 'Africa/Dar_es_Salaam',
  'confirmed_amount': 4200,
  'passes_issued': 3,
  'sales_by_site': [
    {'site_id': 'site-1', 'name': 'Sinza', 'amount': 3000},
    {'site_id': 'site-2', 'name': 'Market', 'amount': 1200},
  ],
};

class _DashboardApi {
  Map<String, Object?>? today = _today;
  bool legacy = false;
  bool sessionsDenied = false;
  bool offline = false;
  String? nextStep;
  int? sessionError;
  int reads = 0;
  final requests = <String>[];

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/v1/owner/dashboard') {
          reads++;
          if (offline) return http.Response('{}', 503);
          return http.Response(
            jsonEncode({
              'router_summary': {'online': 1, 'total': 1},
              'subscription': {'status': 'ACTIVE'},
              'setup_progress': {
                'status': nextStep == null ? 'COMPLETE' : 'IN_PROGRESS',
                'next_step': nextStep,
              },
              if (!legacy) 'today': today,
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/owner/dashboard/session-preview') {
          if (sessionError != null) return http.Response('{}', sessionError!);
          if (sessionsDenied) return http.Response('{}', 403);
          return http.Response('{"meta":{"total":1}}', 200);
        }
        return http.Response('{}', 404);
      }),
    ),
  );
}

Future<void> _open(
  WidgetTester tester,
  _DashboardApi api, {
  String language = 'en',
  String theme = 'light',
  Size size = const Size(390, 844),
  OwnerProfile owner = _owner,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({
    'owner_language': language,
    'owner_theme': theme,
  });
  final app = AppController(await SharedPreferences.getInstance())
    ..signIn(owner);
  await tester.pumpWidget(
    createOwnerApp(
      appController: app,
      fixtureRepository: const FixtureOwnerRepository(),
      dashboardRepository: api.repository,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'washaspot_owner_access_token': 'test-only',
    });
  });

  test('confirmed sales and activated passes are independent of session visibility', () async {
    final api = _DashboardApi()..sessionsDenied = true;
    final snapshot = await api.repository.fetchDashboard(_owner);
    expect(snapshot.connectedSessions, isNull);
    expect(snapshot.wifiSalesTzs, 4200);
    expect(snapshot.passesIssued, 3);
    expect(snapshot.salesBySite!.map((site) => site.name), ['Sinza', 'Market']);
    expect(api.requests, [
      'GET /api/v1/owner/dashboard',
      'GET /api/v1/owner/dashboard/session-preview',
    ]);
  });

  test(
    'partial or inconsistent summaries cannot appear as an empty day',
    () async {
      final api = _DashboardApi();
      for (final invalid in [
        {..._today, 'confirmed_amount': 0},
        {..._today, 'currency': 'USD'},
        {..._today, 'passes_issued': -1},
        {
          ..._today,
          'sales_by_site': [null],
        },
        {
          ..._today,
          'sales_by_site': [
            {'site_id': 's', 'name': 'Sinza', 'amount': 1200},
            {'site_id': 's', 'name': 'Sinza', 'amount': 3000},
          ],
        },
      ]) {
        api.today = invalid;
        final snapshot = await api.repository.fetchDashboard(_owner);
        expect(snapshot.wifiSalesTzs, isNull);
        expect(snapshot.passesIssued, isNull);
        expect(snapshot.salesBySite, isNull);
        expect(snapshot.salesRestricted, isFalse);
        expect(snapshot.connectedSessions, 1);
      }
    },
  );

  testWidgets(
    'Home and pull-to-refresh distinguish unavailable, restricted, zero and confirmed totals',
    (tester) async {
      final api = _DashboardApi()..legacy = true;
      await _open(tester, api);
      expect(find.textContaining('unavailable'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));
      expect(find.text('1 / 1'), findsOneWidget);
      api
        ..legacy = false
        ..today = null;
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your role'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      api.today = {
        ..._today,
        'confirmed_amount': 0,
        'passes_issued': 0,
        'sales_by_site': [],
      };
      await tester.drag(find.text('Dashboard'), const Offset(0, 360));
      await tester.pumpAndSettle();
      expect(find.text('No confirmed Wi-Fi sales today.'), findsOneWidget);
      expect(find.text('TZS'), findsNWidgets(2));
      expect(find.text('0'), findsNWidgets(2));
      await tester.tap(find.text('Sales'));
      await tester.pumpAndSettle();
      api.today = _today;
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('4,200'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(api.reads, 4);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dashboard read failure can be retried without writing data', (
    tester,
  ) async {
    final api = _DashboardApi()..offline = true;
    await _open(tester, api);
    api.offline = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Try again'));
    await tester.pumpAndSettle();
    expect(find.text('4,200'), findsOneWidget);
    expect(api.reads, 2);
    expect(api.requests.every((request) => request.startsWith('GET ')), isTrue);
  });

  for (final language in ['en', 'sw']) {
    for (final theme in ['light', 'dark']) {
      testWidgets(
        'readable selected dashboard cards and site sales in $language $theme',
        (tester) async {
          final api = _DashboardApi()
            ..today = {
              ..._today,
              'confirmed_amount': 123456789,
              'sales_by_site': [
                {
                  'site_id': 'site-1',
                  'name': 'Sinza Central Guest Wi-Fi',
                  'amount': 123456789,
                },
              ],
            };
          await _open(
            tester,
            api,
            language: language,
            theme: theme,
            size: const Size(320, 700),
          );
          final sales = find.text(
            language == 'en' ? 'Wi-Fi sales' : 'Mauzo ya Wi-Fi',
          );
          final sessions = find
              .text(language == 'en' ? 'Connected sessions' : 'Miunganisho')
              .first;
          final routers = find.text(
            language == 'en' ? 'Routers online' : 'Ruta mtandaoni',
          );
          expect(
            tester
                .getSize(
                  find.ancestor(of: sessions, matching: find.byType(Card)),
                )
                .height,
            tester
                .getSize(
                  find.ancestor(of: routers, matching: find.byType(Card)),
                )
                .height,
          );
          for (final label in [sales, sessions]) {
            await tester.tap(label);
            await tester.pumpAndSettle();
            final card = find.ancestor(of: label, matching: find.byType(Card));
            final colors = Theme.of(tester.element(label)).colorScheme;
            expect(tester.widget<Card>(card).color, colors.primary);
            final contrast =
                (colors.onPrimary.computeLuminance() + 0.05) /
                (colors.primary.computeLuminance() + 0.05);
            expect(contrast, greaterThanOrEqualTo(4.5));
            final icon = find.descendant(of: card, matching: find.byType(Icon));
            expect(icon, findsNWidgets(2));
            for (final i in tester.widgetList<Icon>(icon)) {
              expect(i.color, colors.onPrimary);
            }
            final texts = find.descendant(
              of: card,
              matching: find.byType(Text),
            );
            for (final text in tester.widgetList<Text>(texts)) {
              expect(text.style!.color, colors.onPrimary);
              expect(text.overflow, isNot(TextOverflow.ellipsis));
            }
            if (label == sales) {
              expect(find.text('123,456,789'), findsNWidgets(3));
              expect(find.text('Sinza Central Guest Wi-Fi'), findsOneWidget);
              expect(
                find.text(
                  language == 'en'
                      ? 'Confirmed sales'
                      : 'Mauzo yaliyothibitishwa',
                ),
                findsOneWidget,
              );
            }
            expect(tester.takeException(), isNull);
          }
          expect(api.reads, 1);
        },
      );
    }
  }

  testWidgets(
    'setup follows the server step and opens real locations after a fresh sign-in',
    (tester) async {
      final api = _DashboardApi()..nextStep = 'CONNECT_AND_VERIFY_ROUTER';
      await _open(tester, api);
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.text('Add first location'), findsNothing);
      await tester.tap(find.text('Choose location'));
      await tester.pumpAndSettle();
      expect(find.text('Locations'), findsOneWidget);
      api.nextStep = 'PUBLISH_FIRST_WIFI_PASS';
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Step 3 of 3'), findsOneWidget);
      await tester.tap(find.text('Create Wi-Fi plan'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  test('session preview outage keeps the dashboard and does not suppress an expired login', () async {
    final api = _DashboardApi()..sessionError = 503;
    final data = await api.repository.fetchDashboard(_owner);
    expect(data.connectedSessions, isNull);
    expect(data.wifiSalesTzs, 4200);
    api.sessionError = 401;
    await expectLater(
      api.repository.fetchDashboard(_owner),
      throwsA(isA<OwnerRepositoryException>()),
    );
  });

  testWidgets(
    'sales-only members can see assigned totals without setup or issuing vouchers',
    (tester) async {
      final api = _DashboardApi()
        ..nextStep = 'ADD_LOCATION'
        ..sessionsDenied = true;
      await _open(
        tester,
        api,
        owner: const OwnerProfile(
          businessName: 'Shop',
          email: 'agent@example.test',
          initials: 'SA',
          roles: ['SALES_AGENT'],
        ),
      );
      expect(find.text('4,200'), findsOneWidget);
      expect(find.text('Add first location'), findsNothing);
      expect(find.text('Create vouchers'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
