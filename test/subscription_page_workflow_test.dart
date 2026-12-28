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

  @override
  Future<SubscriptionSnapshot> fetchSubscription() async {
    subscriptionReads++;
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
    return const [];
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
          find.text(
            language == 'en'
                ? 'Your WashaSpot subscription'
                : 'Usajili wako wa WashaSpot',
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.text(language == 'en' ? 'Review subscription' : 'Kagua usajili'),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(language == 'en' ? 'Your subscription' : 'Usajili wako'),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'en'
                ? 'Your WashaSpot subscription'
                : 'Usajili wako wa WashaSpot',
          ),
          findsOneWidget,
        );
        expect(repository.subscriptionReads, 1);
      });
    }
  }
}
