import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sales/pages/payment_detail_page.dart';

class _ChangingSaleRepository extends FixtureOwnerRepository {
  int reads = 0;

  @override
  Future<OwnerGuestSale> fetchGuestSale(String saleId) async {
    reads++;
    return OwnerGuestSale(
      saleId: saleId,
      siteId: 'fixture-site-mikocheni',
      status: reads == 1 ? 'PENDING' : 'CONFIRMED',
      amount: 2000,
      currency: 'TZS',
      paymentMethod: 'MOBILE_MONEY',
      durationSeconds: 43200,
      refundStatus: 'NONE',
    );
  }
}

class _PagedSalesRepository extends FixtureOwnerRepository {
  @override
  Future<OwnerSalesPage> fetchGuestSalesPage({
    String? status,
    required int page,
  }) async {
    if (status == 'FAILED') {
      return const OwnerSalesPage(sales: [], hasMore: false);
    }
    if (page == 1) {
      return const OwnerSalesPage(
        sales: [
          OwnerGuestSale(
            saleId: 'fixture-sale-104',
            status: 'PENDING',
            amount: 2000,
            currency: 'TZS',
            paymentMethod: 'MOBILE_MONEY',
          ),
        ],
        hasMore: true,
      );
    }
    return const OwnerSalesPage(
      sales: [
        OwnerGuestSale(
          saleId: 'fixture-sale-106',
          status: 'CONFIRMED',
          amount: 3000,
          currency: 'TZS',
          paymentMethod: 'MOBILE_MONEY',
        ),
      ],
      hasMore: false,
    );
  }
}

class _DeniedSalesRepository extends FixtureOwnerRepository {
  @override
  Future<OwnerGuestSale> fetchGuestSale(String saleId) async {
    throw const OwnerRepositoryException('permissionDenied');
  }
}

void main() {
  testWidgets('payment detail reports an owner permission denial', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'owner_language': 'en'});
    final controller = AppController(await SharedPreferences.getInstance())
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    final repository = _DeniedSalesRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: controller),
          Provider<SalesRepository>.value(value: repository),
          Provider<SiteRepository>.value(value: repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const PaymentDetailPage(saleId: 'sale-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('Payment confirmed'), findsNothing);
  });

  testWidgets('payment list loads the next page and disables empty selection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'owner_language': 'en'});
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
      createOwnerApp(
        appController: controller,
        fixtureRepository: _PagedSalesRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'View and reconcile payments'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Order 104'), findsWidgets);
    await tester.tap(find.text('Load more payments'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Order 106'), findsOneWidget);
    await tester.tap(find.byTooltip('Filter by status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Failed').last);
    await tester.pumpAndSettle();
    expect(find.text('No guest sales are available.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Open selected payment'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('payment detail confirms only after a fresh repository read', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'owner_language': 'en'});
    final controller = AppController(await SharedPreferences.getInstance())
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    final repository = _ChangingSaleRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: controller),
          Provider<SalesRepository>.value(value: repository),
          Provider<SiteRepository>.value(value: repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const PaymentDetailPage(saleId: 'fixture-sale-104'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pending provider confirmation'), findsOneWidget);
    expect(find.text('Payment confirmed'), findsNothing);
    expect(repository.reads, 1);
    await tester.tap(find.widgetWithText(FilledButton, 'Check payment status'));
    await tester.pumpAndSettle();
    expect(find.text('Payment confirmed'), findsOneWidget);
    expect(repository.reads, 2);
  });
}
