import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

// Local UI fixture only. The production entry point remains lib/main.dart.
class _SubscriptionFixture extends FixtureOwnerRepository {
  const _SubscriptionFixture({
    required super.subscriptionStatus,
    required this.renewalStatus,
  });

  final String renewalStatus;

  @override
  Future<SubscriptionSnapshot> fetchSubscription() async =>
      SubscriptionSnapshot(
        status: subscriptionStatus,
        priceAmount: 15000,
        currency: 'TZS',
        billingInterval: 'MONTHLY',
        validUntil: DateTime(2027, 1, 12),
      );

  @override
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  }) async => RenewalStatus(
    renewalId: 'fixture-renewal-001',
    invoiceId: invoiceId,
    paymentStatus: renewalStatus,
    entitlementStatus: renewalStatus == 'CONFIRMED' ? 'ACTIVE' : 'EXPIRED',
    validUntil: renewalStatus == 'CONFIRMED' ? DateTime(2027, 2, 12) : null,
  );

  @override
  Future<RenewalStatus> fetchRenewalStatus(String renewalId) async =>
      RenewalStatus(
        renewalId: renewalId,
        invoiceId: 'fixture-invoice-025',
        paymentStatus: renewalStatus,
        entitlementStatus: renewalStatus == 'CONFIRMED' ? 'ACTIVE' : 'EXPIRED',
        validUntil: renewalStatus == 'CONFIRMED' ? DateTime(2027, 2, 12) : null,
      );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const theme = String.fromEnvironment('PREVIEW_THEME', defaultValue: 'light');
  const language = String.fromEnvironment(
    'PREVIEW_LANGUAGE',
    defaultValue: 'en',
  );
  const status = String.fromEnvironment(
    'PREVIEW_SUBSCRIPTION',
    defaultValue: 'ACTIVE',
  );
  const renewalStatus = String.fromEnvironment(
    'PREVIEW_RENEWAL_STATUS',
    defaultValue: 'PENDING',
  );
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'owner_theme': theme,
    'owner_language': language,
  });
  final controller = AppController(await SharedPreferences.getInstance())
    ..signIn(
      const OwnerProfile(
        ownerId: 'fixture-owner-001',
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    )
    ..setSubscriptionStatus(status);
  runApp(
    createOwnerApp(
      appController: controller,
      fixtureRepository: const _SubscriptionFixture(
        subscriptionStatus: status,
        renewalStatus: renewalStatus,
      ),
    ),
  );
}
