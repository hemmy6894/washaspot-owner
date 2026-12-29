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
  String batchId = 'batch-001';
  String? originalName;
  int? reportedCount;
  String planName = '12-hour pass';
  bool countsAvailable = true;
  bool hasPlan = true;
  bool canIssue = false;
  int requestedQuantity = 20;
  bool deny = false;
  bool empty = false;
  bool secondPage = false;
  int detailReads = 0;
  int writes = 0;
  final pages = <String>[];

  Map<String, Object?> get batch => {
    'batch_id': batchId,
    'site_id': 'site-001',
    'plan_id': 'plan-001',
    'status': status,
    'requested_quantity': requestedQuantity,
    'plan_name': originalName,
    'voucher_count': status == 'READY'
        ? (reportedCount ?? requestedQuantity)
        : 0,
    'redeemed_count': !countsAvailable
        ? null
        : status == 'READY'
        ? 3
        : 0,
    'unused_count': !countsAvailable
        ? null
        : status == 'READY'
        ? requestedQuantity - 3
        : 0,
    'revoked_count': 0,
  };

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        if (request.method != 'GET') writes++;
        final path = request.url.path;
        if (path == '/api/v1/owner/voucher-batches') {
          if (request.method == 'POST') {
            expect(canIssue, isTrue);
            expect(request.headers['Idempotency-Key'], isNotEmpty);
            requestedQuantity = jsonDecode(request.body)['quantity'] as int;
            status = 'READY';
            return _json(batch, 201);
          }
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
        if (path == '/api/v1/owner/voucher-batches/$batchId') {
          detailReads++;
          return _json(batch);
        }
        if (path == '/api/v1/owner/voucher-batches/$batchId/preview') {
          return _json({
            'batch_id': batchId,
            'vouchers': [
              {
                'voucher_id': 'voucher-1',
                'code': 'DEMO1234',
                'qr_payload': 'DEMO1234',
              },
            ],
          });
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
              if (hasPlan)
                {
                  'plan_id': 'plan-001',
                  'site_id': 'site-001',
                  'name': planName,
                  'price_amount': 2000,
                  'currency': 'TZS',
                  'duration_seconds': 43200,
                  'enabled': true,
                  'access_channel': 'VOUCHER_ONLY',
                  'voucher_issuance_enabled': canIssue,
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
  testWidgets('keeps the original batch name after a plan is renamed', (
    tester,
  ) async {
    final api = _Api()
      ..status = 'READY'
      ..originalName = 'Original pass'
      ..planName = 'Renamed';
    await _open(tester, api);
    expect(find.text('Original pass'), findsOneWidget);
    expect(find.textContaining('Renamed'), findsWidgets);
    expect(api.writes, 0);
  });

  testWidgets(
    'partial READY cannot be printed and retry only reads the same batch',
    (tester) async {
      final api = _Api()
        ..status = 'READY'
        ..reportedCount = 7;
      await _open(tester, api);
      await tester.tap(find.textContaining('batch-001').first);
      await tester.pumpAndSettle();
      expect(find.text('Vouchers ready'), findsNothing);
      expect(find.text('Print or export'), findsNothing);
      api.reportedCount = 20;
      await tester.tap(find.text('Check status'));
      await tester.pumpAndSettle();
      expect(find.text('20 vouchers issued'), findsOneWidget);
      expect(api.writes, 0);
      expect(api.detailReads, 2);
    },
  );

  for (final size in [20, 30, 60, 100]) {
    testWidgets(
      'review $size vouchers before requesting and reading back the batch',
      (tester) async {
        final api = _Api()
          ..canIssue = true
          ..empty = true;
        await _open(tester, api);
        await tester.tap(find.text('$size'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Review $size vouchers'));
        await tester.pumpAndSettle();
        expect(api.writes, 0);
        await tester.tap(find.text('Create $size vouchers'));
        await tester.pumpAndSettle();
        expect(api.writes, 1);
        expect(api.requestedQuantity, size);
        expect(api.detailReads, 1);
        expect(find.textContaining('$size vouchers issued'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'a ready card uses a short reference but opens the correct saved batch and codes',
    (tester) async {
      final api = _Api()
        ..status = 'READY'
        ..batchId = '01a2c121-e86b-77ce-adb8-a94d47afa312';
      await _open(tester, api);
      expect(find.textContaining(api.batchId), findsNothing);
      expect(find.textContaining('Mikocheni  ·  VB-47AFA312'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('3 used'), findsOneWidget);
      expect(find.text('20 issued'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        .15,
      );
      await tester.tap(find.textContaining('VB-47AFA312'));
      await tester.pumpAndSettle();
      expect(api.detailReads, 1);
      expect(find.text('17'), findsOneWidget);
      expect(find.textContaining(api.batchId), findsNothing);
      await tester.tap(find.text('View codes'));
      await tester.pumpAndSettle();
      expect(find.text('DEMO1234'), findsOneWidget);
      expect(api.writes, 0);
    },
  );

  testWidgets('quantity and plan selection reach preview without a write', (
    tester,
  ) async {
    final api = _Api()..canIssue = true;
    await _open(tester, api);
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('TZS 2,000'));
    await tester.pumpAndSettle();
    expect(find.textContaining('TZS 2,000'), findsWidgets);
    await tester.tap(find.textContaining('12-hour pass').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review 30 vouchers'));
    await tester.pumpAndSettle();
    expect(find.text('Create 30 vouchers'), findsOneWidget);
    expect(find.text('12-hour pass  ·  30 vouchers'), findsOneWidget);
    expect(api.writes, 0);
  });

  testWidgets(
    'missing counts stay unknown and saved batches survive a missing plan',
    (tester) async {
      final api = _Api()
        ..status = 'READY'
        ..countsAvailable = false
        ..hasPlan = false;
      await _open(tester, api);
      expect(find.text('Review 20 vouchers'), findsNothing);
      expect(find.textContaining('batch-001'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      api.hasPlan = true;
      api.countsAvailable = true;
      await tester.tap(find.byTooltip('Refresh voucher batches'));
      await tester.pumpAndSettle();
      expect(find.text('Review 20 vouchers'), findsOneWidget);
      expect(find.text('20 issued'), findsOneWidget);
      expect(api.writes, 0);
    },
  );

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
    expect(find.text('20'), findsOneWidget);
    await tester.tap(find.text('Review 20 vouchers'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO1234'), findsOneWidget);
    expect(find.text('Sample only. This code cannot be used.'), findsOneWidget);
    expect(api.writes, 0);
    expect(find.text('Create 20 vouchers'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.textContaining('Issuing unavailable'), findsOneWidget);
    expect(api.writes, 0);
    await tester.tap(find.text('Edit batch'));
    await tester.pumpAndSettle();
    expect(find.text('Voucher batches'), findsOneWidget);
  });

  testWidgets('22F checks the same ID, then 22G or 22E', (tester) async {
    final api = _Api();
    await _open(tester, api);
    await tester.tap(find.textContaining('batch-001'));
    await tester.pumpAndSettle();
    expect(find.text('Creating vouchers'), findsOneWidget);
    api.status = 'FAILED';
    await tester.tap(find.text('Check status'));
    await tester.pumpAndSettle();
    expect(find.text('Batch failed'), findsOneWidget);
    await tester.tap(find.text('Review draft'));
    await tester.pumpAndSettle();
    api.status = 'READY';
    await tester.tap(find.textContaining('batch-001').first);
    await tester.pumpAndSettle();
    expect(find.text('Vouchers ready'), findsOneWidget);
    expect(find.textContaining('20 vouchers issued'), findsOneWidget);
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
    expect(find.text('Kagua vocha 20'), findsOneWidget);
    await tester.tap(find.text('Kagua vocha 20'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO1234'), findsOneWidget);
    expect(find.text('Huu ni mfano. Msimbo huu hautumiki.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(api.writes, 0);
  });
}
