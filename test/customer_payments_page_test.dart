import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/settings/pages/business_settings_page.dart';
import 'package:washaspot_owner/features/settings/pages/customer_payments_page.dart';

class _Merchant extends FixtureOwnerRepository
    implements CustomerPaymentsRepository {
  _Merchant(this.status);
  String status;
  bool available = true, ignoreChange = false;
  bool manage = true, voucher = false, confirmed = false;
  String? problem, readError;
  Completer<void>? pending;
  final actions = <GatewayAction>[];

  CustomerPaymentSettings get state => CustomerPaymentSettings(
    id: status == 'DISCONNECTED' ? null : 'version',
    status: status,
    canManage: manage,
    enabled: status != 'PAUSED' && status != 'DISCONNECTED',
    paymentConfirmed: confirmed,
    vouchers: voucher,
    canIssue: available,
  );
  @override
  Future<CustomerPaymentSettings> customerPayments({bool? vouchers}) async {
    if (readError != null) {
      throw OwnerRepositoryException('test', apiCode: readError);
    }
    if (!ignoreChange) voucher = vouchers ?? voucher;
    return state;
  }

  @override
  Future<CustomerPaymentSettings> changeGuestGateway({
    required GatewayAction action,
    required String? gatewayId,
    required String password,
    String? token,
    String? signingSecret,
  }) async {
    expect(password, 'sample');
    expect(gatewayId, state.id);
    if (action == GatewayAction.connect) expect(token, 'example');
    actions.add(action);
    await pending?.future;
    if (problem != null) {
      throw OwnerRepositoryException('test', apiCode: problem);
    }
    status = switch (action) {
      GatewayAction.connect || GatewayAction.enable => 'READY',
      GatewayAction.disable => 'PAUSED',
      GatewayAction.disconnect => 'DISCONNECTED',
    };
    return state;
  }
}

Future<void> _mount(
  WidgetTester t,
  _Merchant repo, {
  String language = 'en',
  bool dark = false,
  bool business = false,
  double width = 393,
}) async {
  t.view.physicalSize = Size(width, 760);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({'owner_language': language});
  final controller = AppController(await SharedPreferences.getInstance());
  if (business) {
    controller.signIn(
      const OwnerProfile(
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
        roles: ['ACCOUNT_OWNER'],
      ),
    );
  }
  await t.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: controller),
        Provider<OwnerSettingsRepository>.value(value: repo),
      ],
      child: MaterialApp(
        theme: dark ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: business
            ? const BusinessSettingsPage()
            : const CustomerPaymentsPage(),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Saved preferences do not confirm guest Wi-Fi or payments', (
    t,
  ) async {
    final repo = _Merchant('PENDING_APPROVAL')
      ..voucher = true
      ..available = false;
    await _mount(t, repo);
    expect(find.text('Verify guest Wi-Fi first.'), findsOneWidget);
    expect(find.textContaining('Guests can’t pay online yet.'), findsOneWidget);
    await _tap(t, find.text('Vouchers'));
    expect(repo.voucher, isFalse);
    expect(
      t.widget<SwitchListTile>(find.byType(SwitchListTile).last).onChanged,
      isNull,
    );
  });
  testWidgets('Missing voucher confirmation requires a fresh read', (t) async {
    final repo = _Merchant('READY')
      ..ignoreChange = true
      ..confirmed = true;
    await _mount(t, repo);
    expect(find.text('Payment confirmed'), findsOneWidget);
    await _tap(t, find.text('Vouchers'));
    expect(find.byType(SwitchListTile), findsNothing);
    await _tap(t, find.text('Try again'));
    expect(
      t.widget<SwitchListTile>(find.byType(SwitchListTile).last).value,
      isFalse,
    );
  });
  testWidgets(
    'pending approval separates owner preference from guest availability',
    (t) async {
      final repo = _Merchant('PENDING_APPROVAL');
      await _mount(t, repo);
      expect(
        find.textContaining('Waiting for WashaSpot approval'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Guests can’t pay online yet.'),
        findsOneWidget,
      );
      expect(find.text('Allow online payments'), findsOneWidget);
      expect(find.text('Payment confirmed'), findsNothing);
      expect(repo.actions, isEmpty);
    },
  );
  testWidgets('a saved preference does not claim checkout is live', (t) async {
    final repo = _Merchant('UNAVAILABLE');
    await _mount(t, repo);
    expect(find.textContaining('Guests can’t pay online yet.'), findsOneWidget);
    expect(find.text('Allow online payments'), findsOneWidget);
    expect(repo.actions, isEmpty);
  });
  testWidgets(
    'business opens customer payments and only one connection is submitted while waiting',
    (t) async {
      final repo = _Merchant('DISCONNECTED')..pending = Completer<void>();
      await _mount(t, repo, business: true);
      await _tap(t, find.text('Customer payments'));
      await _tap(t, find.text('Connect PalmPesa'));
      await _tap(t, find.text('Save changes'));
      expect(repo.actions, isEmpty);
      expect(find.text('Check the details and try again.'), findsOneWidget);
      for (final field in t.widgetList<TextField>(find.byType(TextField))) {
        expect(field.obscureText, isTrue);
        expect(field.enableSuggestions, isFalse);
      }
      await t.enterText(find.byType(TextField).first, 'example');
      await t.enterText(find.byType(TextField).last, 'sample');
      await t.tap(find.text('Save changes'));
      await t.tap(find.text('Save changes'));
      await t.pump();
      expect(repo.actions, [GatewayAction.connect]);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      repo.pending!.complete();
      await t.pumpAndSettle();
      expect(find.text('Awaiting first payment'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets(
    'owner can pause resume replace and disconnect while voucher state stays independent',
    (t) async {
      final repo = _Merchant('READY')..confirmed = true;
      await _mount(t, repo);
      expect(find.byTooltip('Payment confirmed'), findsOneWidget);
      await _tap(t, find.text('Vouchers'));
      expect(repo.voucher, true);
      for (final action in [
        'Pause payments',
        'Enable payments',
        'Save changes',
        'Disconnect PalmPesa',
      ]) {
        await _tap(
          t,
          find.text(switch (action) {
            'Save changes' => 'Replace credentials',
            'Disconnect PalmPesa' => 'Disconnect',
            _ => 'Online payments',
          }),
        );
        if (action == 'Save changes') {
          await t.enterText(find.byType(TextField).first, 'example');
        }
        await t.enterText(find.byType(TextField).last, 'sample');
        await _tap(t, find.text(action).last);
      }
      expect(repo.actions, [
        GatewayAction.disable,
        GatewayAction.enable,
        GatewayAction.connect,
        GatewayAction.disconnect,
      ]);
      expect(find.text('Connect PalmPesa'), findsOneWidget);
      expect(repo.voucher, true);
    },
  );

  testWidgets(
    'wrong password clears password only and never announces success',
    (t) async {
      final repo = _Merchant('DISCONNECTED')
        ..problem = 'GATEWAY_PASSWORD_INVALID';
      await _mount(t, repo);
      await _tap(t, find.text('Connect PalmPesa'));
      await t.enterText(find.byType(TextField).first, 'example');
      await t.enterText(find.byType(TextField).last, 'sample');
      await _tap(t, find.text('Save changes'));
      expect(find.text('Check your WashaSpot password.'), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty,
      );
      expect(find.text('Payment confirmed'), findsNothing);
      await _tap(t, find.byTooltip('Close'));
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets(
    'reload after denial keeps a read-only member out of payment changes',
    (t) async {
      final repo = _Merchant('READY')
        ..readError = 'OWNER_PERMISSION_DENIED'
        ..manage = false;
      await _mount(t, repo);
      expect(find.text('You cannot manage customer payments.'), findsOneWidget);
      repo.readError = null;
      await _tap(t, find.text('Try again'));
      expect(find.text('Replace credentials'), findsNothing);
      expect(
        find.text('Only the account owner can change payments.'),
        findsOneWidget,
      );
      await _tap(t, find.text('Online payments'));
      expect(find.byType(TextField), findsNothing);
    },
  );

  for (final lang in ['en', 'sw']) {
    for (final dark in [true, false]) {
      testWidgets(
        'all customer payment states fit narrow screens in $lang dark=$dark',
        (t) async {
          final repo = _Merchant('DISCONNECTED');
          await _mount(t, repo, language: lang, dark: dark, width: 320);
          await _tap(
            t,
            find.text(lang == 'sw' ? 'Unganisha PalmPesa' : 'Connect PalmPesa'),
          );
          t.view.viewInsets = const FakeViewPadding(bottom: 270);
          addTearDown(t.view.resetViewInsets);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          await _tap(t, find.byTooltip(lang == 'sw' ? 'Funga' : 'Close'));
          t.view.resetViewInsets();
          for (final status in [
            'READY',
            'PAUSED',
            'PENDING_APPROVAL',
            'REPLACE_KEYS',
            'UNAVAILABLE',
          ]) {
            repo.status = status;
            await _tap(t, find.byIcon(Icons.refresh_rounded));
            expect(
              find.text(
                lang == 'sw' ? 'Badilisha taarifa' : 'Replace credentials',
              ),
              findsOneWidget,
            );
            expect(t.takeException(), isNull);
          }
        },
      );
    }
  }
}
