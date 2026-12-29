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
import 'package:washaspot_owner/features/plans/pages/voucher_batch_detail_page.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

class _VoucherApi {
  bool denied = false;
  bool ready = true;
  bool revokeBlocked = true;
  bool failFirstExport = false;
  String exportStatus = 'PENDING';
  String revocationStatus = 'PENDING';
  int exportCreates = 0;
  int exportReads = 0;
  int revokeCreates = 0;
  int revokeReads = 0;
  int batchCreates = 0;
  final exportKeys = <String>[];

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'POST' &&
            path == '/api/v1/owner/voucher-batches') {
          batchCreates++;
        }
        if (path == '/api/v1/owner/voucher-batches/batch-001' &&
            request.method == 'GET') {
          if (denied) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'batch_id': 'batch-001',
            'site_id': 'site-001',
            'plan_id': 'plan-001',
            'status': ready ? 'READY' : 'GENERATING',
            'voucher_count': ready ? 20 : 0,
            'requested_quantity': 20,
            'redeemed_count': ready ? 3 : null,
            'unused_count': ready ? 17 : null,
            'revoked_count': 0,
          });
        }
        if (path == '/api/v1/owner/sites/site-001') {
          return _json({
            'site_id': 'site-001',
            'name': 'Mikocheni',
            'status': 'ACTIVE',
            'time_zone': 'Africa/Dar_es_Salaam',
          });
        }
        if (path == '/api/v1/owner/plans/plan-001') {
          return _json({
            'plan_id': 'plan-001',
            'site_id': 'site-001',
            'name': '12-hour pass',
            'price_amount': 2000,
            'currency': 'TZS',
            'duration_seconds': 43200,
            'enabled': true,
          });
        }
        if (path == '/api/v1/owner/voucher-batches/batch-001/exports' &&
            request.method == 'POST') {
          exportCreates++;
          exportKeys.add(request.headers['idempotency-key'] ?? '');
          if (failFirstExport && exportCreates == 1) {
            return _json({
              'error': {'code': 'NETWORK_UNAVAILABLE', 'message': 'Retry'},
            }, 503);
          }
          return _json({
            'export_id': 'export-001',
            'batch_id': 'batch-001',
            'status': 'PENDING',
          }, 202);
        }
        if (path ==
                '/api/v1/owner/voucher-batches/batch-001/exports/export-001' &&
            request.method == 'GET') {
          exportReads++;
          return _json({
            'export_id': 'export-001',
            'batch_id': 'batch-001',
            'status': exportStatus,
            'download_path': exportStatus == 'READY'
                ? '/api/v1/owner/voucher-batches/batch-001/exports/export-001/download'
                : null,
          });
        }
        if (path == '/api/v1/owner/voucher-batches/batch-001/revocations' &&
            request.method == 'POST') {
          revokeCreates++;
          if (revokeBlocked) {
            return _json({
              'error': {
                'code': 'VOUCHER_REVOCATION_TRANSPORT_DISABLED',
                'message': 'Unavailable',
              },
            }, 503);
          }
          return _json({
            'revocation_id': 'revoke-001',
            'batch_id': 'batch-001',
            'status': 'PENDING',
            'requested_count': 17,
            'revoked_count': 0,
          }, 202);
        }
        if (path ==
                '/api/v1/owner/voucher-batches/batch-001/revocations/revoke-001' &&
            request.method == 'GET') {
          revokeReads++;
          return _json({
            'revocation_id': 'revoke-001',
            'batch_id': 'batch-001',
            'status': revocationStatus,
            'requested_count': 17,
            'revoked_count': revocationStatus == 'CONFIRMED' ? 17 : 0,
          });
        }
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
}

Future<void> _open(WidgetTester tester, _VoucherApi api) async {
  tester.view.physicalSize = const Size(393, 844);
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
  SharedPreferences.setMockInitialValues({});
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
        home: const VoucherBatchDetailPage(batchId: 'batch-001'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final status in ['EXPIRED', 'FAILED']) {
    testWidgets(
      '22B $status requires explicit retry and never issues another batch',
      (tester) async {
        final api = _VoucherApi()..exportStatus = status;
        await _open(tester, api);
        for (final label in [
          'Print or export',
          'Prepare PDF',
          'Check status',
        ]) {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(
          find.text(status == 'EXPIRED' ? 'PDF expired' : 'PDF unavailable'),
          findsOneWidget,
        );
        expect(find.text('Download PDF'), findsNothing);
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(api.exportCreates, 1);
        await tester.tap(find.text('Prepare PDF'));
        await tester.pumpAndSettle();
        expect(api.exportCreates, 2);
        expect(api.exportKeys[0], isNot(api.exportKeys[1]));
        expect(api.batchCreates, 0);
      },
    );
  }

  testWidgets('22B reuses one export key and only polls the saved ID', (
    tester,
  ) async {
    final api = _VoucherApi()..failFirstExport = true;
    await _open(tester, api);
    expect(find.text('20'), findsOneWidget);
    await tester.tap(find.text('Print or export'));
    await tester.pumpAndSettle();
    expect(find.text('PDF  ·  A4'), findsOneWidget);
    expect(find.text('6 per page'), findsOneWidget);
    await tester.tap(find.text('Prepare PDF'));
    await tester.pumpAndSettle();
    expect(api.exportCreates, 1);
    await tester.tap(find.text('Prepare PDF'));
    await tester.pumpAndSettle();
    expect(api.exportCreates, 2);
    expect(api.exportKeys[0], api.exportKeys[1]);
    expect(find.text('Preparing PDF'), findsOneWidget);
    api.exportStatus = 'READY';
    await tester.tap(find.text('Check status'));
    await tester.pumpAndSettle();
    expect(find.text('PDF ready'), findsOneWidget);
    expect(api.exportReads, 1);
    expect(api.batchCreates, 0);
  });

  testWidgets('22D shows backend block, never false revocation success', (
    tester,
  ) async {
    final api = _VoucherApi();
    await _open(tester, api);
    await tester.tap(find.text('Cancel unused vouchers'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel 17 unused vouchers?'), findsOneWidget);
    await tester.tap(find.text('Cancel 17 vouchers'));
    await tester.pumpAndSettle();
    expect(find.textContaining('private RADIUS'), findsOneWidget);
    expect(find.textContaining('unused codes were revoked'), findsNothing);
    expect(api.revokeCreates, 1);
    expect(api.batchCreates, 0);
    await tester.tap(find.text('Keep vouchers'));
    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('22D remains pending until same revocation ID confirms', (
    tester,
  ) async {
    final api = _VoucherApi()..revokeBlocked = false;
    await _open(tester, api);
    await tester.tap(find.text('Cancel unused vouchers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel 17 vouchers'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Revocation request is pending'),
      findsOneWidget,
    );
    expect(find.text('17 unused codes were revoked.'), findsNothing);
    api.revocationStatus = 'CONFIRMED';
    await tester.tap(find.text('Check status'));
    await tester.pumpAndSettle();
    expect(find.text('17 unused codes were revoked.'), findsOneWidget);
    expect(api.revokeCreates, 1);
    expect(api.revokeReads, 1);
  });

  testWidgets('22C denies detail and a nonready batch has no actions', (
    tester,
  ) async {
    final api = _VoucherApi()..denied = true;
    await _open(tester, api);
    expect(find.textContaining('permission'), findsWidgets);
    api.denied = false;
    api.ready = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Generating vouchers'), findsWidgets);
    expect(find.text('Print or export'), findsNothing);
    expect(find.text('Cancel unused vouchers'), findsNothing);
    expect(api.batchCreates, 0);
  });
}
