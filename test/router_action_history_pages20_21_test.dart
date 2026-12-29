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
import 'package:washaspot_owner/features/routers/pages/router_action_detail_page.dart';
import 'package:washaspot_owner/features/routers/pages/router_action_history_page.dart';

http.Response _json(Map<String, Object?> value, [int status = 200]) =>
    http.Response(
      jsonEncode(value),
      status,
      headers: {'content-type': 'application/json'},
    );

class _HistoryApi {
  bool denied = false;
  bool empty = false;
  bool wrongStatusId = false;
  String status = 'UNVERIFIED';
  int historyReads = 0;
  int statusReads = 0;
  int writes = 0;

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method != 'GET') writes++;
        if (request.method == 'GET' &&
            path.endsWith('/routers/router-001/actions')) {
          historyReads++;
          if (denied) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': empty
                ? <Object>[]
                : <Object>[
                    {
                      'request_id': 'request-043',
                      'action': 'REBOOT',
                      'status': 'CONFIRMED',
                      'safe_summary': 'Readback confirmed.',
                      'requested_at': '2026-12-20T07:11:00Z',
                    },
                    {
                      'request_id': 'request-044',
                      'action': 'SHUTDOWN',
                      'status': 'UNVERIFIED',
                      'safe_summary': 'Outcome unknown.',
                      'requested_at': '2026-12-20T08:05:00Z',
                    },
                  ],
            'meta': {'current_page': 1, 'last_page': 1, 'per_page': 100},
          });
        }
        if (request.method == 'GET' && path.endsWith('/actions/request-044')) {
          statusReads++;
          return _json({
            'request_id': wrongStatusId
                ? 'someone-elses-request'
                : 'request-044',
            'action': 'SHUTDOWN',
            'status': status,
            'safe_summary': 'Status returned by the owner API.',
            'requested_at': '2026-12-20T08:05:00Z',
          });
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
  _HistoryApi api, {
  String language = 'en',
  String mode = 'light',
}) async {
  tester.view.physicalSize = const Size(393, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  FlutterSecureStorage.setMockInitialValues({});
  await const FlutterSecureStorage().write(
    key: 'washaspot_owner_access_token',
    value: 'owner-test-token',
  );
  SharedPreferences.setMockInitialValues({
    'owner_language': language,
    'owner_theme': mode,
  });
  final controller = AppController(await SharedPreferences.getInstance())
    ..signIn(
      const OwnerProfile(
        businessName: 'Test owner',
        email: 'owner@example.test',
        initials: 'TO',
      ),
    )
    ..setSubscriptionStatus('ACTIVE');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: controller),
        Provider<RouterActionRepository>.value(value: api.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
        home: const RouterActionHistoryPage(
          router: RouterSummary(
            name: 'Router 01',
            site: 'Mikocheni',
            routerId: 'router-001',
            minutesSinceReport: 1,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('17A and 17B $language $mode', (tester) async {
        final api = _HistoryApi();
        await _open(tester, api, language: language, mode: mode);
        expect(find.byType(RouterActionHistoryPage), findsOneWidget);
        expect(find.byKey(const ValueKey('request-043')), findsOneWidget);
        expect(find.byKey(const ValueKey('request-044')), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('request-044')));
        await tester.pumpAndSettle();
        expect(find.byType(RouterActionDetailPage), findsOneWidget);
        expect(find.text('request-044'), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);
        expect(api.writes, 0);
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(api.statusReads, 1);
        expect(api.writes, 0);
        await tester.tap(find.byType(TextButton).last);
        await tester.pumpAndSettle();
        expect(find.byType(RouterActionHistoryPage), findsOneWidget);
        expect(api.historyReads, 2);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('17A empty and denied history never invent actions', (
    tester,
  ) async {
    final api = _HistoryApi()..denied = true;
    await _open(tester, api);
    expect(find.text('Router action history is unavailable'), findsOneWidget);
    expect(find.byKey(const ValueKey('request-044')), findsNothing);
    api.denied = false;
    api.empty = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No router actions have been requested.'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(api.writes, 0);
  });

  testWidgets('17B rejects a status for another request', (tester) async {
    final api = _HistoryApi()
      ..wrongStatusId = true
      ..status = 'CONFIRMED';
    await _open(tester, api);
    await tester.tap(find.byKey(const ValueKey('request-044')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Not verified'), findsOneWidget);
    expect(
      find.text('WashaSpot returned an unexpected response.'),
      findsOneWidget,
    );
    expect(api.statusReads, 1);
    expect(api.writes, 0);
  });

  testWidgets('17A footer returns past action review to router detail', (
    tester,
  ) async {
    final api = _HistoryApi();
    await _open(tester, api);
    final navigator = Navigator.of(
      tester.element(find.byType(RouterActionHistoryPage)),
    );
    navigator.pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Router detail destination')),
      ),
    );
    await tester.pumpAndSettle();
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Router controls')),
      ),
    );
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Action review')),
      ),
    );
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const RouterActionHistoryPage(
          router: RouterSummary(
            name: 'Router 01',
            site: 'Mikocheni',
            routerId: 'router-001',
            minutesSinceReport: 1,
          ),
          backToRouterDepth: 3,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to router'));
    await tester.pumpAndSettle();
    expect(find.text('Router detail destination'), findsOneWidget);
    expect(find.text('Action review'), findsNothing);
    expect(api.writes, 0);
  });

  for (final outcome in <String, String>{
    'REQUESTED': 'Awaiting verification',
    'CONFIRMED': 'Confirmed',
    'FAILED': 'The router action failed',
    'UNVERIFIED': 'Still not verified',
  }.entries) {
    testWidgets('17B presents returned ${outcome.key} status', (tester) async {
      final api = _HistoryApi()..status = outcome.key;
      await _open(tester, api);
      await tester.tap(find.byKey(const ValueKey('request-044')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(
        find.text(outcome.value),
        outcome.key == 'CONFIRMED' ? findsNWidgets(2) : findsOneWidget,
      );
      expect(api.statusReads, 1);
      expect(api.writes, 0);
    });
  }

  test('action history fetches every owner-scoped page', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-test-token',
    );
    final pages = <String>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/owner/routers/router-001/actions');
          final page = request.url.queryParameters['page']!;
          pages.add(page);
          return _json({
            'data': List.generate(
              page == '1' ? 100 : 1,
              (index) => {
                'request_id': 'request-$page-$index',
                'action': 'REBOOT',
                'status': 'UNVERIFIED',
                'safe_summary': 'Not verified.',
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
    final actions = await repository.fetchRouterActionHistory(
      routerId: 'router-001',
    );
    expect(actions.length, 101);
    expect(pages, ['1', '2']);
  });
}
