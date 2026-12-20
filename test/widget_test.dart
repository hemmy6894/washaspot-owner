import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/pages/router_detail_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('selected icon and label use the same theme accent', () {
    final darkTheme = WashaSpotTheme.dark();
    final lightTheme = WashaSpotTheme.light();

    final accent = darkTheme.extension<OwnerSemanticColors>()!.accent;
    final selectedStates = {WidgetState.selected};
    final darkSelectedIconColor = darkTheme.navigationBarTheme.iconTheme!
        .resolve(selectedStates)!
        .color;
    final darkSelectedLabelColor = darkTheme.navigationBarTheme.labelTextStyle!
        .resolve(selectedStates)!
        .color;
    final lightSelectedIconTheme = lightTheme.navigationBarTheme.iconTheme!
        .resolve(selectedStates);
    final lightSelectedLabelColor = lightTheme
        .navigationBarTheme
        .labelTextStyle!
        .resolve(selectedStates)!
        .color;

    expect(darkSelectedIconColor, accent);
    expect(darkSelectedLabelColor, accent);
    expect(accent, const Color(0xFF72E0CF));
    expect(lightSelectedIconTheme, isNull);
    expect(lightSelectedLabelColor, lightTheme.colorScheme.primary);
    expect(lightTheme.scaffoldBackgroundColor, const Color(0xFFECF4F2));
    expect(lightTheme.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(lightTheme.colorScheme.primary, const Color(0xFF00675E));
    expect(darkTheme.scaffoldBackgroundColor, const Color(0xFF101B1F));
    expect(darkTheme.colorScheme.surface, const Color(0xFF18272D));
    expect(darkTheme.colorScheme.primary, const Color(0xFF006C60));
    expect(darkTheme.colorScheme.onSurface, const Color(0xFFEDF7F6));
  });

  testWidgets('owner signs in with email code and reaches dashboard', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences);
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    await tester.enterText(find.byType(TextFormField).last, 'fixture-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Verify it’s you'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Verify and sign in'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(appController.owner, isNotNull);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Create vouchers'), findsOneWidget);
    expect(find.text('Sales by site'), findsOneWidget);
  });

  testWidgets('business owner can open and submit Create Business', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(preferences),
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create a business account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your business'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Country and time zone'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Create business'));
    await tester.pumpAndSettle();
    expect(
      find.text('Business details are ready for account setup.'),
      findsOneWidget,
    );
  });

  testWidgets('password recovery sends a link and confirms password update', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(preferences),
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Forgot your password?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);

    await tester.tap(find.text('Open reset link · Preview'));
    await tester.pumpAndSettle();
    expect(find.text('Set a new password'), findsOneWidget);
    final passwordFields = find.byType(TextFormField);
    await tester.enterText(passwordFields.at(0), 'new-password-123');
    await tester.enterText(passwordFields.at(1), 'new-password-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Save new password'));
    await tester.pumpAndSettle();
    expect(find.text('Password updated'), findsOneWidget);
  });

  testWidgets('expired access hides voucher creation from the dashboard', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences);
    appController.signIn(
      const OwnerProfile(
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    );
    appController.previewExpiredAccess(true);

    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Renew subscription'), findsOneWidget);
    expect(find.text('Create vouchers'), findsNothing);
    expect(find.text('Sales by site'), findsNothing);
    expect(find.text('Management access is locked'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Renew subscription'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile money phone number'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Request payment · TZS 15,000'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Payment pending'), findsWidgets);
    await tester.tap(find.text('Show confirmed'));
    await tester.pumpAndSettle();
    expect(find.text('Renewal confirmed'), findsWidgets);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Renew subscription'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Request payment · TZS 15,000'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show failed'));
    await tester.pumpAndSettle();
    expect(find.text('Renewal failed'), findsWidgets);
  });

  testWidgets('owner can review and open a renewal invoice', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    appController.previewSetup(true);
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscription').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'View invoices'));
    await tester.pumpAndSettle();
    expect(find.text('Renewal invoices'), findsOneWidget);
    await tester.tap(find.textContaining('WS-025'));
    await tester.pumpAndSettle();
    expect(find.text('Invoice details'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
  });

  testWidgets('first-time setup reveals the next unfinished step only', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences);
    appController.signIn(
      const OwnerProfile(
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    );
    appController.previewSetup(false);

    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Add your first location'), findsOneWidget);
    expect(find.text('Connect your router'), findsNothing);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Add your first location'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add location'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Mikocheni');
    await tester.enterText(find.byType(TextField).at(1), 'Venue Wi-Fi');
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();

    expect(find.text('Connect your router'), findsOneWidget);
    expect(find.text('Create your first Wi-Fi pass'), findsNothing);
  });

  testWidgets('owner can register and verify a router from site details', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    appController.previewSetup(true);
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Add router or access point'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('MikroTik router'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Register and continue'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Continue to authorized setup'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Accounting check'), findsOneWidget);
    expect(
      find.text('Waiting for the test session to report.'),
      findsOneWidget,
    );
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Router setup verified'), findsWidgets);
    expect(
      find.text(
        'The router is reachable and both guest sign-in and accounting checks passed.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'locations, site details, and router detail follow PDF ordering',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      final appController = AppController(preferences)
        ..signIn(
          const OwnerProfile(
            businessName: 'Demo Networks',
            email: 'owner@example.test',
            initials: 'DN',
          ),
        );
      await tester.pumpWidget(
        createOwnerApp(
          appController: appController,
          fixtureRepository: const FixtureOwnerRepository(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.tap(find.text('Sites').last);
      await tester.pumpAndSettle();
      expect(find.text('Sites and network equipment'), findsOneWidget);
      expect(
        find.text('2 routers · 1 monitored AP · 32 sessions'),
        findsOneWidget,
      );
      expect(find.text('Add location'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Add location'));
      await tester.pumpAndSettle();
      expect(
        find.text('Set up a site for routers and guest Wi-Fi.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Filter by status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Needs attention').last);
      await tester.pumpAndSettle();
      expect(find.text('Mikocheni'), findsNothing);
      expect(find.text('Sinza'), findsOneWidget);
      await tester.tap(find.text('Filter by status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All sites').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mikocheni').last);
      await tester.pumpAndSettle();
      expect(find.text('Router 01'), findsOneWidget);
      expect(find.text('Router 03'), findsOneWidget);
      await tester.tap(find.text('Router 01'));
      await tester.pumpAndSettle();
      expect(find.text('Guest Wi-Fi is active'), findsOneWidget);
      expect(find.text('Open router controls'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Open router controls'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Router controls'), findsOneWidget);
      expect(find.text('Review pause'), findsOneWidget);
      expect(find.text('Review reboot or shutdown'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Review pause'));
      await tester.pumpAndSettle();
      expect(find.text('Pause guest Wi-Fi?'), findsOneWidget);
      expect(find.text('New guests won’t be able to sign in'), findsOneWidget);
      expect(find.text('32 people are already connected'), findsOneWidget);
      await tester.tap(find.text('Keep Wi-Fi on'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      expect(find.text('Router 01'), findsOneWidget);
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      expect(find.text('Mikocheni'), findsOneWidget);
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      expect(find.text('Sites and network equipment'), findsOneWidget);
    },
  );

  testWidgets('owner opens site uptime and its event history', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View site uptime'));
    await tester.pumpAndSettle();
    expect(find.text('APs and uptime'), findsOneWidget);
    await tester.tap(find.text('View event history'));
    await tester.pumpAndSettle();
    expect(find.text('Uptime events'), findsOneWidget);
    expect(find.text('Device reporting restored'), findsOneWidget);
  });

  testWidgets('access point setup reports monitoring availability state', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Add router or access point'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Access point').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Save and check support'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Monitoring not available yet'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Check monitoring status'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lobby access point'), findsOneWidget);
  });

  testWidgets('router pause and session details remain read-only in preview', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Router 01').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Open router controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause guest Wi-Fi').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm pause'));
    await tester.pumpAndSettle();
    expect(find.text('Pause requested'), findsWidgets);
    expect(find.textContaining('DEMO-ACT-042'), findsOneWidget);
    expect(
      find.text('Check the same request. Do not submit it again.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
    await tester.pumpAndSettle();
    expect(find.text('Guest Wi-Fi paused'), findsWidgets);
    expect(find.text('Pause confirmed'), findsOneWidget);
    expect(find.text('New guest sign-ins are blocked.'), findsOneWidget);
    await tester.tap(find.text('View change history'));
    await tester.pumpAndSettle();
    expect(find.text('Router action history'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Review resume'));
    await tester.pumpAndSettle();
    expect(find.text('Router reachable'), findsOneWidget);
    expect(find.text('Original expiry applies'), findsOneWidget);
    await tester.tap(find.text('Keep guest Wi-Fi paused'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View connected users and uptime'));
    await tester.pumpAndSettle();
    expect(find.text('Active customers'), findsOneWidget);
    await tester.tap(find.text('Guest #104'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Read-only session'), findsOneWidget);
  });

  testWidgets('shutdown remains a staging state and history is read only', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Router 01').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Open router controls'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(TextButton, 'Review reboot or shutdown'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shut down RouterOS').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Staging only'), findsWidgets);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Verify shutdown access'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verify and review request'), findsOneWidget);
    expect(find.text('Verification code'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Verify and review request'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Shutdown requested'), findsWidgets);
    expect(find.text('Check status only'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check status only'));
    await tester.pumpAndSettle();
    expect(find.text('Action not confirmed'), findsOneWidget);
    expect(find.text('What to do next'), findsOneWidget);
    expect(find.text('View action history'), findsOneWidget);
    await tester.tap(find.textContaining('DEMO-ACT-044'));
    await tester.pumpAndSettle();
    expect(find.text('Request details'), findsOneWidget);
    expect(find.text('Check status only'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check status only'));
    await tester.pumpAndSettle();
    expect(find.text('Still not verified'), findsOneWidget);
    expect(find.textContaining('Do not resend'), findsOneWidget);
  });

  testWidgets('reboot review and verified recovery are inline states', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Router 01').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Open router controls'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(TextButton, 'Review reboot or shutdown'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reboot router').last);
    await tester.pumpAndSettle();
    expect(find.text('Reboot router?'), findsOneWidget);
    expect(find.text('Restore network service'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Authorize reboot'));
    await tester.pumpAndSettle();
    expect(find.text('Reboot requested'), findsOneWidget);
    expect(find.textContaining('DEMO-ACT-043'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
    await tester.pumpAndSettle();
    expect(find.text('Router back online'), findsOneWidget);
    expect(find.text('Recovery verified'), findsOneWidget);
    await tester.tap(find.text('View action history'));
    await tester.pumpAndSettle();
    expect(find.text('Router action history'), findsOneWidget);
  });

  testWidgets('stale router opens the unreachable state and history action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppController>.value(
        value: appController,
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const RouterDetailPage(
            router: RouterSummary(
              name: 'Router 02',
              site: 'Sinza',
              minutesSinceReport: 18,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Router not responding'), findsOneWidget);
    expect(find.text('We can’t reach this router right now'), findsOneWidget);
    expect(find.text('Check router status'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check router status'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Still cannot reach this router'),
      findsOneWidget,
    );
    expect(find.text('View action history'), findsOneWidget);
  });

  testWidgets(
    'Wi-Fi plan review and bandwidth deployment states are local to their pages',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      final appController = AppController(preferences)
        ..signIn(
          const OwnerProfile(
            businessName: 'Demo Networks',
            email: 'owner@example.test',
            initials: 'DN',
          ),
        );
      await tester.pumpWidget(
        createOwnerApp(
          appController: appController,
          fixtureRepository: const FixtureOwnerRepository(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.tap(find.text('Plans').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('24-hour pass'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Published'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Back to Wi-Fi plans'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Create a plan'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Preview and publish'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Review Wi-Fi plan'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Publish plan'));
      await tester.pumpAndSettle();
      expect(find.text('Plan published'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage bandwidth profiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Review deployment'));
      await tester.pumpAndSettle();
      expect(find.text('Guest access expiry is unchanged'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm deployment'));
      await tester.pumpAndSettle();
      expect(find.text('Verification pending'), findsOneWidget);
    },
  );

  testWidgets(
    'voucher batch preview, failure, print and revocation states are local',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      final appController = AppController(preferences)
        ..signIn(
          const OwnerProfile(
            businessName: 'Demo Networks',
            email: 'owner@example.test',
            initials: 'DN',
          ),
        );
      await tester.pumpWidget(
        createOwnerApp(
          appController: appController,
          fixtureRepository: const FixtureOwnerRepository(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.tap(find.text('Plans').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voucher batches'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Review and generate'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Review batch'));
      await tester.pumpAndSettle();
      expect(find.text('Preview voucher'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Generate 100 vouchers'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Generating vouchers'), findsOneWidget);
      await tester.tap(find.text('Show failed batch'));
      await tester.pumpAndSettle();
      expect(find.text('Generation failed'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Review voucher draft'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to voucher batches'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekday batch'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Print or export batch'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Print or export'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Download printable PDF'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review revocation of unused codes'));
      await tester.pumpAndSettle();
      expect(find.text('Revoke unused codes?'), findsOneWidget);
    },
  );

  testWidgets(
    'sales, reports, and agent access workflows remain in their features',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      final appController = AppController(preferences)
        ..signIn(
          const OwnerProfile(
            businessName: 'Demo Networks',
            email: 'owner@example.test',
            initials: 'DN',
          ),
        );
      await tester.pumpWidget(
        createOwnerApp(
          appController: appController,
          fixtureRepository: const FixtureOwnerRepository(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.tap(find.text('Sales').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Guest payment activity'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Order 104'));
      await tester.pumpAndSettle();
      expect(find.text('Pending provider confirmation'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Check payment status'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confirmed'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports and exports'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Generate report'));
      await tester.pumpAndSettle();
      expect(find.text('Preparing report'), findsWidgets);
      await tester.tap(find.text('Show failed result'));
      await tester.pumpAndSettle();
      expect(find.text('Report could not be generated'), findsWidgets);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Review report filters'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show ready result'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Download report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to reports'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Resellers and agents'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Invite reseller or agent'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Send invitation'));
      await tester.pumpAndSettle();
      expect(find.text('Invitation sent'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'View agents'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agent 01'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Review assignments'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save assignments'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review suspension'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm suspension'));
      await tester.pumpAndSettle();
      expect(find.text('Access suspended'), findsWidgets);
    },
  );

  testWidgets(
    'owner settings cover roles, audit, templates, integrations, and branding',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      final appController = AppController(preferences)
        ..signIn(
          const OwnerProfile(
            businessName: 'Demo Networks',
            email: 'owner@example.test',
            initials: 'DN',
          ),
        );
      await tester.pumpWidget(
        createOwnerApp(
          appController: appController,
          fixtureRepository: const FixtureOwnerRepository(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.tap(find.text('More').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Business').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Business branding'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Edit brand assets'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save and preview'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Review branding changes'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Publish branding'));
      await tester.pumpAndSettle();
      expect(find.text('Guest portal updated'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('People and permissions'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Review changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm roles'));
      await tester.pumpAndSettle();
      expect(find.text('Permissions updated'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Audit and activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guest Wi-Fi paused'));
      await tester.pumpAndSettle();
      expect(find.text('Audit event'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      if (find.text('Business settings').evaluate().isEmpty) {
        await tester.tap(find.text('Business').last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('SMS and email templates'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Pass receipt'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save draft'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Review and publish version'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Publish version'));
      await tester.pumpAndSettle();
      expect(find.text('Template versions'), findsOneWidget);
    },
  );

  testWidgets('integrations show approved scopes without credential values', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      );
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Business').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Integrations and API'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reporting client'));
    await tester.pumpAndSettle();
    expect(find.text('Credential value is not displayed.'), findsOneWidget);
    expect(find.text('Sales reports only · No router access'), findsOneWidget);
  });

  testWidgets('Dashboard fits phone widths in both themes and languages', (
    tester,
  ) async {
    for (final size in [const Size(390, 844), const Size(360, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
        for (final languageCode in ['en', 'sw']) {
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          final appController = AppController(preferences)
            ..signIn(
              const OwnerProfile(
                businessName: 'Demo Networks',
                email: 'owner@example.test',
                initials: 'DN',
              ),
            );
          await appController.setThemeMode(themeMode);
          await appController.setLanguageCode(languageCode);

          await tester.pumpWidget(
            createOwnerApp(
              appController: appController,
              fixtureRepository: const FixtureOwnerRepository(),
            ),
          );
          await tester.pumpAndSettle(const Duration(seconds: 2));
          expect(tester.takeException(), isNull);
          expect(
            find.text(languageCode == 'en' ? 'Dashboard' : 'Muhtasari'),
            findsOneWidget,
          );
        }
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
