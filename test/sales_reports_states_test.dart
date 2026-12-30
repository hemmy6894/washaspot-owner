import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sales/pages/reports_page.dart';
import 'package:washaspot_owner/features/sales/pages/payment_detail_page.dart';
import 'package:washaspot_owner/features/sales/pages/sales_page.dart';
import 'package:washaspot_owner/features/sales/pages/guest_payment_activity_page.dart';

class _Sales extends FixtureOwnerRepository {
  String state = 'PENDING', format = 'PDF', refund = 'NONE';
  bool unavailable = false, denied = false, zero = false, missing = false;
  final keys = <String>[];
  String? requestedPeriod, requestedStatus;
  String? requestedSite, requestedRouter, requestedFrom, requestedTo;
  bool filtersOffline = false;

  @override
  Future<ReportFilters> fetchReportFilters() async {
    if (filtersOffline) {
      throw const OwnerRepositoryException('networkUnavailable');
    }
    return ReportFilters(DateTime(2026, 12, 30), const [
      ReportLocation('sinza', 'Sinza', {'r1': 'NJ 01', 'r2': 'NJ 02'}),
      ReportLocation('other', 'Mikocheni', {'r3': 'Office'}),
      ReportLocation('empty', 'Empty site', {}),
    ]);
  }

  bool onlyRefunds = false, onlyToday = false;
  OwnerGuestSale get sale => OwnerGuestSale(
    saleId: 'WS-T1',
    siteName: 'Sinza',
    localTime: DateTime.utc(2027, 1, 1, 0, 05),
    businessDate: '2027-01-01',
    amount: 500,
    currency: 'TZS',
    status: state,
    refundStatus: refund,
    paymentMethod: 'VOUCHER',
    durationSeconds: 43200,
  );
  @override
  Future<OwnerSalesSummary> fetchTodaySalesSummary() async {
    if (denied) throw const OwnerRepositoryException('permissionDenied');
    return OwnerSalesSummary(
      confirmedAmount: zero ? 0 : 500,
      pendingCount: state == 'PENDING' ? 1 : 0,
      refundCount: sale.hasRefundActivity ? 1 : 0,
      latest: zero ? [] : [sale],
    );
  }

  @override
  Future<OwnerSalesPage> fetchGuestSalesPage({
    String? status,
    bool refunds = false,
    bool today = false,
    required int page,
  }) async {
    if (unavailable) throw const OwnerRepositoryException('networkUnavailable');
    requestedStatus = status;
    onlyRefunds = refunds;
    onlyToday = today;
    return OwnerSalesPage(
      sales:
          (status == null || status == state) &&
              (!refunds || sale.hasRefundActivity)
          ? [sale]
          : [],
      hasMore: false,
    );
  }

  @override
  Future<OwnerGuestSale> fetchGuestSale(String saleId) async => sale;
  OwnerReportExport get result => OwnerReportExport(
    exportId: '1',
    status: state,
    format: format,
    downloadPath: missing ? null : '/api/v1/owner/reports/exports/1/download',
  );
  @override
  Future<OwnerReportExport> createGuestSalesExport({
    String period = 'this_month',
    String? from,
    String? to,
    required String format,
    String? siteId,
    String? routerId,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    this.format = format;
    requestedPeriod = period;
    requestedSite = siteId;
    requestedRouter = routerId;
    requestedFrom = from;
    requestedTo = to;
    if (unavailable) throw const OwnerRepositoryException('networkUnavailable');
    return result;
  }

  @override
  Future<OwnerReportExport> fetchReportExport(String exportId) async => result;
  @override
  Future<Uint8List> downloadReportExport(OwnerReportExport export) async =>
      throw const OwnerRepositoryException('reportExpiredHint');
}

Future<void> _open(
  WidgetTester tester,
  Widget screen,
  _Sales repo, {
  bool sw = false,
}) async {
  tester.view.physicalSize = const Size(320, 680);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'owner_language': sw ? 'sw' : 'en'});
  final app = AppController(await SharedPreferences.getInstance())
    ..setSubscriptionStatus('ACTIVE');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        Provider<SalesRepository>.value(value: repo),
        Provider<ReportRepository>.value(value: repo),
      ],
      child: MaterialApp(
        theme: sw ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: Scaffold(body: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

void main() {
  Future<void> select(WidgetTester t, String text) async {
    final item = find.text(text).last;
    await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    await t.pumpAndSettle();
  }

  testWidgets('custom calendar and location select only a matching router', (
    t,
  ) async {
    final repo = _Sales();
    await _open(t, const ReportsPage(), repo);
    expect(find.text('Router'), findsNothing);
    await select(t, 'All locations');
    await select(t, 'Sinza');
    await select(t, 'All routers');
    expect(find.text('Office'), findsNothing);
    await select(t, 'NJ 02');
    await select(t, 'This month');
    await select(t, 'Custom dates');
    await select(t, 'From');
    await select(t, '15');
    await select(t, 'Done');
    await select(t, 'To');
    await select(t, '23');
    await select(t, 'Done');
    await select(t, 'CSV');
    await select(t, 'Create report');
    expect(repo.requestedSite, 'sinza');
    expect(repo.requestedRouter, 'r2');
    expect(repo.requestedFrom, '2026-12-15');
    expect(repo.requestedTo, '2026-12-23');
    expect(repo.format, 'CSV');
    expect(find.text('Preparing report'), findsOneWidget);
    expect(find.text('NJ 02'), findsOneWidget);
    expect(find.text('23/12/2026'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('changing location clears the router and changes retry key', (
    t,
  ) async {
    final repo = _Sales()..unavailable = true;
    await _open(t, const ReportsPage(), repo);
    for (final text in [
      'All locations',
      'Sinza',
      'All routers',
      'NJ 01',
      'Create report',
      'Review report',
      'Sinza',
      'Mikocheni',
    ]) {
      await select(t, text);
    }
    expect(find.text('NJ 01'), findsNothing);
    await select(t, 'All routers');
    expect(find.text('NJ 02'), findsNothing);
    await select(t, 'Office');
    await select(t, 'Mikocheni');
    await select(t, 'Empty site');
    expect(find.text('No routers'), findsOneWidget);
    await select(t, 'Empty site');
    await select(t, 'All locations');
    expect(find.text('Router'), findsNothing);
    repo.unavailable = false;
    await select(t, 'Create report');
    expect(repo.requestedRouter, isNull);
    expect(repo.requestedSite, isNull);
    expect(repo.requestedFrom, isNull);
    expect(repo.keys.toSet(), hasLength(2));
  });

  testWidgets(
    'Kiswahili retry loads filters and clears custom dates for presets',
    (t) async {
      final repo = _Sales()..filtersOffline = true;
      await _open(t, const ReportsPage(), repo, sw: true);
      await select(t, 'Mwezi huu');
      expect(find.text('Tarehe maalum'), findsNothing);
      await select(t, 'Leo');
      await select(t, 'Leo');
      await select(t, 'Mwezi huu');
      repo.filtersOffline = false;
      for (final text in [
        'Pakia maeneo tena',
        'Maeneo yote',
        'Sinza',
        'Ruta zote',
        'NJ 01',
        'Mwezi huu',
        'Tarehe maalum',
        'Tarehe maalum',
        'Leo',
        'Andaa ripoti',
      ]) {
        await select(t, text);
      }
      expect(repo.requestedPeriod, 'today');
      expect(repo.requestedRouter, 'r1');
      expect(repo.format, 'PDF');
      expect(repo.requestedFrom, isNull);
      expect(repo.requestedTo, isNull);
    },
  );

  testWidgets(
    'today refund shortcut maintains date and switches to unverified',
    (t) async {
      final repo = _Sales()
        ..state = 'CONFIRMED'
        ..refund = 'REQUESTED';
      await _open(t, const SalesPage(), repo);
      await tap(t, 'Refunds');
      expect(repo.onlyToday, isTrue);
      expect(repo.onlyRefunds, isTrue);
      expect(find.text('TZS 500'), findsOneWidget);
      await tap(t, 'Unverified');
      expect(repo.requestedStatus, 'RECONCILIATION_REQUIRED');
      expect(repo.onlyRefunds, isFalse);
      expect(repo.onlyToday, isTrue);
      expect(find.text('TZS 500'), findsNothing);
    },
  );

  testWidgets('change report period after a failed request uses a new key', (
    t,
  ) async {
    final repo = _Sales()..unavailable = true;
    await _open(t, const ReportsPage(), repo);
    await tap(t, 'Create report');
    expect(repo.requestedPeriod, 'this_month');
    await tap(t, 'Review report');
    await tap(t, 'This month');
    await t.tap(find.text('Last 7 days').last);
    await t.pumpAndSettle();
    repo.unavailable = false;
    await tap(t, 'Create report');
    expect(repo.requestedPeriod, 'last_7_days');
    expect(repo.keys.toSet(), hasLength(2));
    expect(find.text('Preparing report'), findsOneWidget);
  });
  for (final entry in [
    ('NONE', 'No confirmed refund'),
    ('PENDING', 'Awaiting confirmation'),
    ('CONFIRMED', 'Money returned'),
    ('FAILED', 'Refund failed'),
    ('RECONCILIATION_REQUIRED', 'Awaiting confirmation'),
    ('OTHER', 'Not reported'),
  ]) {
    testWidgets('refund ${entry.$1} reads the saved status', (t) async {
      final repo = _Sales()
        ..state = 'CONFIRMED'
        ..refund = entry.$1;
      await _open(t, const PaymentDetailPage(saleId: 'WS-T1'), repo);
      expect(find.text('Today  ·  00:05'), findsOneWidget);
      expect(find.text('Voucher'), findsOneWidget);
      await t.drag(find.byType(ListView), const Offset(0, -190));
      await t.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
    });
  }
  for (final state in [
    'FAILED',
    'PENDING',
    'RECONCILIATION_REQUIRED',
    'OTHER',
  ]) {
    testWidgets('exclude $state from confirmed sales', (t) async {
      await _open(
        t,
        const PaymentDetailPage(saleId: 'WS-T1'),
        _Sales()..state = state,
      );
      await t.drag(find.byType(ListView), const Offset(0, -190));
      await t.pumpAndSettle();
      expect(find.text('Excluded from confirmed sales.'), findsOneWidget);
      expect(find.text('Confirmed'), findsNothing);
    });
  }
  testWidgets('denied sales never show amounts', (t) async {
    await _open(t, const SalesPage(), _Sales()..denied = true);
    expect(find.text('Access restricted'), findsOneWidget);
    expect(find.textContaining('TZS'), findsNothing);
  });
  testWidgets('zero and missing settlement remain distinct in Kiswahili', (
    t,
  ) async {
    await _open(t, const SalesPage(), _Sales()..zero = true, sw: true);
    expect(find.text('TZS 0'), findsOneWidget);
    expect(find.text('Hakuna taarifa'), findsOneWidget);
    expect(find.text('Hakuna malipo leo'), findsOneWidget);
  });
  testWidgets('recover from offline and filter pending payments', (t) async {
    final repo = _Sales()..unavailable = true;
    await _open(t, const GuestPaymentActivityPage(), repo);
    expect(find.text('Could not load payments'), findsOneWidget);
    repo.unavailable = false;
    await tap(t, 'Try again');
    await tap(t, 'Pending');
    expect(
      find.textContaining('Pending payments are excluded'),
      findsOneWidget,
    );
    expect(find.text('Voucher  ·  00:05'), findsOneWidget);
  });
  for (final format in ['PDF', 'CSV']) {
    testWidgets('$format waits for readiness and handles expiry at download', (
      t,
    ) async {
      final repo = _Sales();
      await _open(t, const ReportsPage(), repo);
      await tap(t, format);
      await tap(t, 'Create report');
      expect(find.text('Preparing report'), findsOneWidget);
      expect(find.text('Download $format'), findsNothing);
      repo.state = 'READY';
      await tap(t, 'Check status');
      await tap(t, 'Download $format');
      expect(find.text('Report expired'), findsOneWidget);
      expect(repo.keys, hasLength(1));
      await tap(t, 'Review report');
      expect(find.text('Create report'), findsOneWidget);
    });
  }
  testWidgets(
    'lost response reuses key and missing file cannot be downloaded',
    (t) async {
      final repo = _Sales()..unavailable = true;
      await _open(t, const ReportsPage(), repo);
      await tap(t, 'Create report');
      await tap(t, 'Review report');
      repo
        ..unavailable = false
        ..state = 'READY'
        ..missing = true;
      await tap(t, 'Create report');
      expect(repo.keys, hasLength(2));
      expect(repo.keys.first, repo.keys.last);
      expect(find.text('Export failed'), findsOneWidget);
      expect(find.text('Download PDF'), findsNothing);
      await tap(t, 'Back to reports');
      repo.state = 'FAILED';
      await tap(t, 'Create report');
      expect(repo.keys.first, isNot(repo.keys.last));
      expect(find.text('Export failed'), findsOneWidget);
    },
  );
}
