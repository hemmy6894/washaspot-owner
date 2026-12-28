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
import 'package:washaspot_owner/features/plans/pages/voucher_batches_page.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json'},
);

class _Api {
  String status = 'GENERATING';
  bool deny = false;
  bool empty = false;
  bool secondPage = false;
  int detailReads = 0;
  int writes = 0;
  final pages = <String>[];

  Map<String, Object?> get batch => {
    'batch_id': 'batch-001',
    'site_id': 'site-001',
    'plan_id': 'plan-001',
    'status': status,
    'requested_quantity': 20,
    'voucher_count': status == 'READY' ? 20 : 0,
    'redeemed_count': status == 'READY' ? 3 : 0,
    'unused_count': status == 'READY' ? 17 : 0,
    'revoked_count': 0,
  };

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        if (request.method != 'GET') writes++;
        final path = request.url.path;
        if (path == '/api/v1/owner/voucher-batches') {
          final page = request.url.queryParameters['page'] ?? '';
          pages.add(page);
          if (deny) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': empty
                ? []
                : [
                    page == '2' ? {...batch, 'batch_id': 'batch-002'} : batch,
                  ],
            'meta': {
              'current_page': int.parse(page),
              'last_page': secondPage ? 2 : 1,
            },
          });
        }
        if (path == '/api/v1/owner/voucher-batches/batch-001') {
          detailReads++;
          return _json(batch);
        }
        if (path == '/api/v1/owner/sites') {
          return _json({
            'data': [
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
        if (path == '/api/v1/owner/plans') {
          return _json({
            'data': [
              {
                'plan_id': 'plan-001',
                'site_id': 'site-001',
                'name': '12-hour pass',
                'price_amount': 2000,
                'currency': 'TZS',
                'duration_seconds': 43200,
                'enabled': true,
                'access_channel': 'VOUCHER_ONLY',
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
}

Future<void> _open(
  WidgetTester tester,
  _Api api, {
  String language = 'en',
  String theme = 'light',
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
    value: 'test-token',
  );
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'owner_language': language,
    'owner_theme': theme,
  });
  final app = AppController(await SharedPreferences.getInstance())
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
        ChangeNotifierProvider<AppController>.value(value: app),
        Provider<VoucherRepository>.value(value: api.repository),
        Provider<SiteRepository>.value(value: api.repository),
        Provider<WifiPlanRepository>.value(value: api.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
        home: const VoucherBatchesPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('voucher list reads every API page without issuing', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'test-token',
    );
    final api = _Api()..secondPage = true;
    final batches = await api.repository.fetchVoucherBatches();
    expect(batches.map((batch) => batch.batchId).toList(), [
      'batch-001',
      'batch-002',
    ]);
    expect(api.pages, ['1', '2']);
    expect(api.writes, 0);
  });

  testWidgets('22/22A review sample, no issuance, and Back', (tester) async {
    final api = _Api();
    await _open(tester, api);
    expect(find.text('Voucher batches'), findsOneWidget);
    expect(find.text('20 vouchers'), findsOneWidget);
    await tester.tap(find.text('Review and generate'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO-ONLY'), findsOneWidget);
    expect(find.text('Not redeemable'), findsOneWidget);
    expect(api.writes, 0);
    await tester.tap(find.text('Generate 20 vouchers'));
    await tester.pumpAndSettle();
    expect(find.textContaining('private voucher provisioner'), findsOneWidget);
    expect(api.writes, 0);
    await tester.tap(find.text('Back to batch details'));
    await tester.pumpAndSettle();
    expect(find.text('Voucher batches'), findsOneWidget);
  });

  testWidgets('22F checks the same ID, then 22G or 22E', (tester) async {
    final api = _Api();
    await _open(tester, api);
    await tester.tap(find.textContaining('batch-001'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for confirmation'), findsOneWidget);
    api.status = 'FAILED';
    await tester.tap(find.text('Check batch status'));
    await tester.pumpAndSettle();
    expect(find.text('Generation failed'), findsOneWidget);
    await tester.tap(find.text('Review voucher draft'));
    await tester.pumpAndSettle();
    api.status = 'READY';
    await tester.tap(find.textContaining('batch-001').first);
    await tester.pumpAndSettle();
    expect(find.text('Batch batch-001 ready'), findsOneWidget);
    expect(find.textContaining('20 vouchers created once'), findsOneWidget);
    expect(api.detailReads, 3);
    expect(api.writes, 0);
  });

  testWidgets('22 denied retry and empty; Kiswahili dark fits', (tester) async {
    final api = _Api()..deny = true;
    await _open(
      tester,
      api,
      language: 'sw',
      theme: 'dark',
      size: const Size(320, 700),
    );
    expect(find.textContaining('ruhusa'), findsWidgets);
    api.deny = false;
    api.empty = true;
    await tester.tap(find.text('Jaribu tena'));
    await tester.pumpAndSettle();
    expect(find.text('Makundi ya vocha'), findsOneWidget);
    expect(find.text('Kagua na uunde'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(api.writes, 0);
  });
}
