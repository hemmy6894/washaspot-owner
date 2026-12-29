import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/subscription/pages/subscription_page.dart';

class _SubscriptionRepository implements SubscriptionRepository {
  int subscriptionReads = 0;
  int invoiceReads = 0;
  bool fail = false;
  List<OwnerInvoice> invoices = const [];

  @override
  Future<SubscriptionSnapshot> fetchSubscription() async {
    subscriptionReads++;
    if (fail) throw const OwnerRepositoryException('apiRequestFailed');
    return SubscriptionSnapshot(
      status: 'ACTIVE',
      priceAmount: 15000,
      currency: 'TZS',
      billingInterval: 'MONTHLY',
      validUntil: DateTime(2027, 1, 12),
    );
  }

  @override
  Future<List<OwnerInvoice>> fetchInvoices() async {
    invoiceReads++;
    if (fail) throw const OwnerRepositoryException('apiRequestFailed');
    return invoices;
  }

  @override
  Future<RenewalPreview> fetchRenewalPreview() => throw UnimplementedError();
  @override
  Future<RenewalStatus> fetchRenewalStatus(String id) =>
      throw UnimplementedError();
  @override
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  }) => throw UnimplementedError();
}

void main() {
  for (final language in ['en', 'sw']) {
    for (final dark in [false, true]) {
      testWidgets('subscription review and Back work in $language '
          '${dark ? 'dark' : 'light'}', (tester) async {
        SharedPreferences.setMockInitialValues({
          'owner_language': language,
          'owner_theme': dark ? 'dark' : 'light',
        });
        final controller = AppController(await SharedPreferences.getInstance())
          ..signIn(
            const OwnerProfile(
              businessName: 'Test business',
              email: 'owner@example.test',
              initials: 'TB',
            ),
          );
        final repository = _SubscriptionRepository();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AppController>.value(value: controller),
              Provider<SubscriptionRepository>.value(value: repository),
            ],
            child: MaterialApp(
              theme: WashaSpotTheme.light(),
              darkTheme: WashaSpotTheme.dark(),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: const SubscriptionPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(repository.subscriptionReads, 1);
        expect(
          find.text(language == 'en' ? 'Subscription' : 'Usajili'),
          findsOneWidget,
        );
        await tester.tap(
          find.text(
            language == 'en' ? 'Review subscription' : 'Angalia usajili',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'en' ? 'Review subscription' : 'Maelezo ya usajili',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(
          find.text(language == 'en' ? 'Subscription' : 'Usajili'),
          findsOneWidget,
        );
        expect(repository.subscriptionReads, 1);
      });
    }
  }

  testWidgets(
    'subscription and invoice retry, empty, paid and back on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final app = AppController(await SharedPreferences.getInstance())
        ..signIn(
          const OwnerProfile(
            businessName: 'Long owner name at a guest Wi-Fi location',
            email: 'owner@example.test',
            initials: 'OT',
          ),
        );
      final repo = _SubscriptionRepository()..fail = true;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: app),
            Provider<SubscriptionRepository>.value(value: repo),
          ],
          child: MaterialApp(
            theme: WashaSpotTheme.light(),
            home: const SubscriptionPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      repo.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      repo.fail = true;
      await tester.tap(find.text('View invoices'));
      await tester.pumpAndSettle();
      repo.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No owner invoices were returned.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      repo.invoices = [
        OwnerInvoice(
          invoiceId: 'WS-51',
          amount: 15000,
          currency: 'TZS',
          status: 'CONFIRMED',
          issuedAt: DateTime(2027, 1, 3),
        ),
      ];
      await tester.tap(find.text('View invoices'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('January 2027'));
      await tester.pumpAndSettle();
      expect(find.text('Amount paid'), findsOneWidget);
      expect(find.text('Renew subscription'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Invoices'), findsOneWidget);
      expect(repo.invoiceReads, 3);
      expect(repo.subscriptionReads, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
