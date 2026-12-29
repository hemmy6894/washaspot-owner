import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/subscription/renewal_attempt_store.dart';
import 'package:washaspot_owner/features/subscription/widgets/renewal_payment_sheet.dart';

class _RenewalRepository implements SubscriptionRepository {
  _RenewalRepository({
    this.conflict = false,
    this.wrongInvoice = false,
    this.pendingRenewalId,
    this.paymentStatus = 'PENDING',
    this.entitlementStatus = 'PENDING',
  });

  final bool conflict;
  final bool wrongInvoice;
  final String? pendingRenewalId;
  final String paymentStatus;
  final String entitlementStatus;
  int requests = 0;
  int statusReads = 0;
  final List<String> requestKeys = [];

  @override
  Future<RenewalPreview> fetchRenewalPreview() async => RenewalPreview(
    invoiceId: 'invoice-1',
    amount: 15000,
    currency: 'TZS',
    invoiceStatus: 'PENDING',
    entitlementStatus: 'PENDING',
    provider: 'PALMPESA',
    paymentMethod: 'MOBILE_MONEY',
    pendingRenewalId: pendingRenewalId,
  );

  @override
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  }) async {
    requests++;
    requestKeys.add(idempotencyKey);
    if (conflict) {
      throw OwnerRepositoryException(
        'renewalAlreadyPending',
        apiCode: 'RENEWAL_ALREADY_PENDING',
      );
    }
    return RenewalStatus(
      renewalId: 'renewal-1',
      invoiceId: wrongInvoice ? 'different' : 'invoice-1',
      paymentStatus: paymentStatus,
      entitlementStatus: entitlementStatus,
      validUntil: paymentStatus == 'CONFIRMED' ? DateTime(2027, 2, 12) : null,
    );
  }

  @override
  Future<RenewalStatus> fetchRenewalStatus(String renewalId) async {
    statusReads++;
    return RenewalStatus(
      renewalId: 'renewal-1',
      invoiceId: wrongInvoice ? 'different' : 'invoice-1',
      paymentStatus: paymentStatus,
      entitlementStatus: entitlementStatus,
    );
  }

  @override
  Future<SubscriptionSnapshot> fetchSubscription() =>
      throw UnimplementedError();

  @override
  Future<List<OwnerInvoice>> fetchInvoices() => throw UnimplementedError();
}

class _DeferredPreview extends _RenewalRepository {
  final first = Completer<RenewalPreview>();
  int reads = 0;

  @override
  Future<RenewalPreview> fetchRenewalPreview() {
    if (++reads == 1) return first.future;
    return super.fetchRenewalPreview();
  }
}

class _PaidDashboardFixture extends FixtureOwnerRepository {
  _PaidDashboardFixture() : super(subscriptionStatus: 'EXPIRED');

  bool paid = false;
  int dashboardReads = 0;

  @override
  Future<DashboardSnapshot> fetchDashboard(OwnerProfile owner) {
    dashboardReads++;
    return FixtureOwnerRepository(
      subscriptionStatus: paid ? 'ACTIVE' : 'EXPIRED',
    ).fetchDashboard(owner);
  }

  @override
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  }) async {
    paid = true;
    return RenewalStatus(
      renewalId: 'fixture-renewal-confirmed',
      invoiceId: invoiceId,
      paymentStatus: 'CONFIRMED',
      entitlementStatus: 'ACTIVE',
      validUntil: DateTime(2027, 2, 12),
    );
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Widget> sheet(
    _RenewalRepository repository, {
    OwnerInvoice? invoice,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          ownerId: 'owner-1',
          businessName: 'Test business',
          email: 'owner@example.test',
          initials: 'TB',
        ),
      );
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: controller),
        Provider<SubscriptionRepository>.value(value: repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        home: Scaffold(body: RenewalPaymentSheet(invoice: invoice)),
      ),
    );
  }

  testWidgets('reopening a pending renewal resumes status without a new POST', (
    tester,
  ) async {
    final repository = _RenewalRepository();
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '+255712345678');
    await tester.pump();
    await tester.tap(find.text('Request payment · TZS 15,000'));
    await tester.pumpAndSettle();
    expect(repository.requests, 1);
    expect(find.text('Check payment status'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    expect(repository.statusReads, 1);
    expect(repository.requests, 1);
    expect(find.text('Check payment status'), findsOneWidget);
    expect(find.text('Request payment · TZS 15,000'), findsNothing);
  });

  testWidgets('existing unresolved renewal blocks another payment request', (
    tester,
  ) async {
    final repository = _RenewalRepository(conflict: true);
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '+255712345678');
    await tester.pump();
    await tester.tap(find.text('Request payment · TZS 15,000'));
    await tester.pumpAndSettle();
    expect(repository.requests, 1);
    expect(find.text('Request payment · TZS 15,000'), findsNothing);
    expect(
      find.textContaining('An earlier payment request is unresolved'),
      findsWidgets,
    );
    final saved = await const RenewalAttemptStore().read(
      'owner-1',
      'invoice-1',
    );
    expect(saved?.blocked, isTrue);
  });

  testWidgets('server pending attempt resumes on a new device without a POST', (
    tester,
  ) async {
    final repository = _RenewalRepository(pendingRenewalId: 'renewal-1');
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    expect(repository.statusReads, 1);
    expect(repository.requests, 0);
    expect(find.text('Check payment status'), findsOneWidget);
  });

  testWidgets('payment alone does not show access restored', (tester) async {
    final repository = _RenewalRepository(
      pendingRenewalId: 'renewal-1',
      paymentStatus: 'CONFIRMED',
      entitlementStatus: 'PENDING',
    );
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    expect(find.text('Subscription renewed'), findsNothing);
    expect(find.text('Check payment status'), findsOneWidget);
  });

  testWidgets('failed payment retries with a new idempotency key', (
    tester,
  ) async {
    await const RenewalAttemptStore().clear('owner-1', 'invoice-1');
    expect(
      await const RenewalAttemptStore().read('owner-1', 'invoice-1'),
      isNull,
    );
    final repository = _RenewalRepository(paymentStatus: 'FAILED');
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0712345678');
    await tester.pump();
    await tester.tap(find.text('Request payment · TZS 15,000'));
    await tester.pumpAndSettle();
    expect(repository.requests, 1);
    expect(find.text('Payment failed'), findsWidgets);
    expect(repository.requests, 1);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repository.requests, 2);
    expect(repository.requestKeys[0], isNot(repository.requestKeys[1]));
  });

  testWidgets('confirmed payment and active entitlement show success', (
    tester,
  ) async {
    await const RenewalAttemptStore().clear('owner-1', 'invoice-1');
    expect(
      await const RenewalAttemptStore().read('owner-1', 'invoice-1'),
      isNull,
    );
    final repository = _RenewalRepository(
      paymentStatus: 'CONFIRMED',
      entitlementStatus: 'ACTIVE',
    );
    await tester.pumpWidget(await sheet(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0712345678');
    await tester.pump();
    await tester.tap(find.text('Request payment · TZS 15,000'));
    await tester.pumpAndSettle();
    expect(repository.requests, 1);
    expect(find.text('12 Feb 2027'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('confirmed renewal reloads Dashboard before management unlocks', (
    tester,
  ) async {
    await const RenewalAttemptStore().clear(
      'owner-dashboard-test',
      'fixture-invoice-025',
    );
    final preferences = await SharedPreferences.getInstance();
    final app = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          ownerId: 'owner-dashboard-test',
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('EXPIRED');
    final repository = _PaidDashboardFixture();
    await tester.pumpWidget(
      createOwnerApp(appController: app, fixtureRepository: repository),
    );
    await tester.pumpAndSettle();
    expect(app.hasSubscriptionAccess, isFalse);
    await tester.tap(find.text('Renew subscription'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0712345678');
    await tester.pump();
    await tester.tap(find.text('Request payment · TZS 15,000'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    expect(repository.dashboardReads, 2);
    expect(app.hasSubscriptionAccess, isTrue);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(repository.dashboardReads, 2);
    expect(app.hasSubscriptionAccess, isTrue);
    expect(find.text('Create vouchers'), findsOneWidget);
  });

  testWidgets('another invoice or changed amount never opens a payment form', (
    tester,
  ) async {
    final repo = _RenewalRepository();
    for (final invoice in const [
      OwnerInvoice(
        invoiceId: 'old',
        amount: 15000,
        currency: 'TZS',
        status: 'PENDING',
      ),
      OwnerInvoice(
        invoiceId: 'invoice-1',
        amount: 12000,
        currency: 'TZS',
        status: 'PENDING',
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await sheet(repo, invoice: invoice));
      await tester.pumpAndSettle();
      expect(find.textContaining('invoice has changed'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(repo.requests, 0);
    }
  });
  testWidgets(
    'a confirmed status for a different invoice cannot restore access',
    (tester) async {
      final repo = _RenewalRepository(
        pendingRenewalId: 'renewal-1',
        wrongInvoice: true,
        paymentStatus: 'CONFIRMED',
        entitlementStatus: 'ACTIVE',
      );
      await tester.pumpWidget(await sheet(repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check payment status'));
      await tester.pumpAndSettle();
      expect(repo.statusReads, 2);
      expect(repo.requests, 0);
      expect(find.text('Subscription renewed'), findsNothing);
      expect(find.text('Payment unverified'), findsOneWidget);
    },
  );
  testWidgets(
    'confirmed without active access survives closing and reopening the sheet',
    (tester) async {
      final repo = _RenewalRepository(paymentStatus: 'CONFIRMED');
      await tester.pumpWidget(await sheet(repo));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0712345678');
      await tester.pump();
      await tester.tap(find.text('Request payment · TZS 15,000'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await sheet(repo));
      await tester.pumpAndSettle();
      expect(repo.statusReads, 1);
      expect(repo.requests, 1);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Subscription renewed'), findsNothing);
    },
  );

  testWidgets(
    'empty phone and rapid submit do not create extra renewal attempts',
    (tester) async {
      final repo = _RenewalRepository();
      await tester.pumpWidget(await sheet(repo));
      await tester.pumpAndSettle();
      final action = find.text('Request payment · TZS 15,000');
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(repo.requests, 0);
      await tester.enterText(find.byType(TextField), '0712345678');
      await tester.pump();
      await tester.tap(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(repo.requests, 1);
      expect(find.text('Payment pending'), findsOneWidget);
    },
  );

  testWidgets(
    'slow and denied renewal previews cannot initiate payment and retry is read-only',
    (tester) async {
      final repo = _DeferredPreview();
      await tester.pumpWidget(await sheet(repo));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      repo.first.completeError(
        const OwnerRepositoryException('permissionDenied'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('do not have permission'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(repo.reads, 2);
      expect(repo.requests, 0);
    },
  );
  testWidgets(
    'the phone field and validation remain reachable with the keyboard open',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 230);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final repo = _RenewalRepository();
      await tester.pumpWidget(await sheet(repo));
      await tester.pumpAndSettle();
      final action = find.text('Request payment · TZS 15,000');
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Enter the mobile-money phone number.'), findsOneWidget);
      expect(repo.requests, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
