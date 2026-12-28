import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/features/routers/pages/router_detail_page.dart';
import 'package:washaspot_owner/features/routers/widgets/router_connection_sheet.dart';
import 'package:washaspot_owner/features/routers/widgets/router_onboarding_sheet.dart';
import 'package:washaspot_owner/features/auth/pages/accept_invitation_page.dart';
import 'package:washaspot_owner/features/sites/pages/connect_router_page.dart';
import 'package:washaspot_owner/features/sites/pages/site_detail_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'invited new user sets a password and receives MFA sign-in guidance',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient(
            (request) async => http.Response(
              jsonEncode({
                'member_id': 'member-001',
                'status': 'ACTIVE',
                'mfa_required': true,
              }),
              200,
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppController>.value(
              value: AppController(preferences),
            ),
            Provider<AuthRepository>.value(value: repository),
          ],
          child: MaterialApp(
            theme: WashaSpotTheme.light(),
            home: AcceptInvitationPage(token: 'a' * 64),
          ),
        ),
      );
      expect(find.text('Accept invitation'), findsWidgets);
      await tester.enterText(
        find.byType(TextFormField).first,
        'a-long-new-password',
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'a-long-new-password',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Accept invitation'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Invitation accepted. Sign in with your email and complete email verification.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('API site router card opens the existing router detail', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(preferences);
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/owner/sites/site-001') {
            return http.Response(
              jsonEncode({
                'site': {
                  'site_id': 'site-001',
                  'name': 'Mikocheni',
                  'status': 'ACTIVE',
                  'time_zone': 'Africa/Dar_es_Salaam',
                },
                'router_count': 1,
                'online_router_count': 0,
                'ap_count': 0,
                'routers': [
                  {
                    'router_id': 'router-001',
                    'site_id': 'site-001',
                    'display_name': 'Router 01H',
                    'private_reachability': 'UNKNOWN',
                    'guest_readiness': 'NOT_VERIFIED',
                    'last_seen_at': null,
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/owner/routers/router-001') {
            return http.Response(
              jsonEncode({
                'router_id': 'router-001',
                'site_id': 'site-001',
                'display_name': 'Router 01H',
                'private_reachability': 'UNKNOWN',
                'guest_readiness': 'NOT_VERIFIED',
                'last_seen_at': null,
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/owner/routers/router-001/actions') {
            return http.Response(
              jsonEncode({
                'data': [],
                'meta': {'last_page': 1},
              }),
              200,
            );
          }
          if (request.url.path ==
              '/api/v1/owner/routers/router-001/onboarding') {
            return http.Response(
              jsonEncode({
                'router_id': 'router-001',
                'status': 'NOT_STARTED',
                'connection_configured': false,
                'automatic_setup_available': false,
              }),
              200,
            );
          }
          if (request.url.path ==
              '/api/v1/owner/routers/router-001/verifications') {
            return http.Response(
              jsonEncode({
                'data': [],
                'meta': {'last_page': 1},
              }),
              200,
            );
          }
          if (request.url.path ==
              '/api/v1/owner/routers/router-001/connection') {
            return http.Response(
              jsonEncode({'router_id': 'router-001', 'configured': false}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: controller),
          Provider<AuthRepository>.value(value: repository),
          Provider<SiteRepository>.value(value: repository),
          Provider<RouterSetupRepository>.value(value: repository),
          Provider<RouterActionRepository>.value(value: repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const SiteDetailPage(siteName: 'Mikocheni', siteId: 'site-001'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Router 01H'), findsOneWidget);
    await tester.tap(find.text('Router 01H'));
    await tester.pumpAndSettle();
    expect(find.text('Router registration saved'), findsOneWidget);
    expect(find.text('Continue to authorized setup'), findsOneWidget);
    expect(find.text('Open router controls'), findsNothing);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Continue to authorized setup'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Connect your router'), findsOneWidget);
    await tester.tap(find.text('Open installer instructions'));
    await tester.pumpAndSettle();
    expect(find.text('Installer setup'), findsOneWidget);
    expect(find.text('Router 01H · Mikocheni'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Continue to authorized setup'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Router connection settings'), findsWidgets);
    expect(
      find.widgetWithText(FilledButton, 'Enter connection manually'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Start setup'), findsNothing);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    expect(find.text('Connect your router'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    expect(find.text('Router registration saved'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    expect(find.text('Router 01H'), findsOneWidget);
  });

  testWidgets('router setup retries a failed initial status read', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final preferences = await SharedPreferences.getInstance();
    var reads = 0;
    var starts = 0;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path ==
                  '/api/v1/owner/routers/router-001/onboarding') {
            reads += 1;
            return http.Response(
              jsonEncode({
                'error': {'code': 'API_ERROR', 'message': 'Unavailable'},
              }),
              503,
            );
          }
          if (request.method == 'POST') starts += 1;
          return http.Response('{}', 404);
        }),
      ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(
            value: AppController(preferences),
          ),
          Provider<RouterSetupRepository>.value(value: repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      const RouterOnboardingSheet(routerId: 'router-001'),
                ),
                child: const Text('Open setup'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open setup'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Start setup'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Try again'));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(starts, 0);
  });

  testWidgets(
    'automatic router setup waits for peer installation before verification',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final preferences = await SharedPreferences.getInstance();
      var started = 0;
      var reads = 0;
      var installed = false;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            if (request.method == 'POST') {
              started++;
              return http.Response(
                jsonEncode({
                  'router_id': 'router-001',
                  'status': 'PENDING',
                  'automatic_setup_available': true,
                  'connection_configured': false,
                  'expires_at': DateTime.now()
                      .add(const Duration(minutes: 20))
                      .toIso8601String(),
                  'command': '/tool fetch url="https://api.test/setup"',
                }),
                201,
              );
            }
            reads++;
            return http.Response(
              jsonEncode({
                'router_id': 'router-001',
                'status': installed ? 'PEER_INSTALLED' : 'NOT_STARTED',
                'automatic_setup_available': true,
                'connection_configured': installed,
              }),
              200,
            );
          }),
        ),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppController>.value(
              value: AppController(preferences),
            ),
            Provider<RouterSetupRepository>.value(value: repository),
          ],
          child: MaterialApp(
            theme: WashaSpotTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) =>
                        const RouterOnboardingSheet(routerId: 'router-001'),
                  ),
                  child: const Text('Open setup'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open setup'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Start setup'));
      await tester.pump();
      expect(started, 1);
      expect(find.textContaining('/tool fetch'), findsOneWidget);
      expect(find.text('Verify router identity'), findsNothing);
      installed = true;
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(reads, greaterThanOrEqualTo(2));
      expect(find.text('Verify router identity'), findsOneWidget);
      await tester.tap(find.text('Verify router identity'));
      await tester.pumpAndSettle();
      expect(started, 1);
    },
  );

  testWidgets('manual router peer waits for server installation', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final preferences = await SharedPreferences.getInstance();
    var installed = false;
    var reads = 0;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          reads++;
          return http.Response(
            jsonEncode({
              'router_id': 'router-001',
              'status': installed ? 'PEER_INSTALLED' : 'MANUAL_CLAIMED',
              'automatic_setup_available': false,
              'connection_configured': true,
            }),
            200,
          );
        }),
      ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(
            value: AppController(preferences),
          ),
          Provider<RouterSetupRepository>.value(value: repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      const RouterOnboardingSheet(routerId: 'router-001'),
                ),
                child: const Text('Open setup'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open setup'));
    await tester.pumpAndSettle();
    expect(find.text('Pairing received'), findsOneWidget);
    expect(find.text('Verify router identity'), findsNothing);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    expect(reads, greaterThanOrEqualTo(2));
    expect(find.text('Verify router identity'), findsNothing);
    installed = true;
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verify router identity'), findsOneWidget);
  });

  testWidgets('pending router verification resumes by its saved ID', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final preferences = await SharedPreferences.getInstance();
    var posted = 0;
    var fetched = 0;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/verifications')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'verification_id': 'pending-001',
                    'kind': 'PRIVATE_REACHABILITY',
                    'status': 'PENDING',
                    'safe_summary': 'Running',
                  },
                ],
                'meta': {'last_page': 1},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/verifications/pending-001')) {
            fetched++;
            return http.Response(
              jsonEncode({
                'verification_id': 'pending-001',
                'kind': 'PRIVATE_REACHABILITY',
                'status': 'PASSED',
                'safe_summary': 'Passed',
              }),
              200,
            );
          }
          if (request.method == 'POST') posted++;
          return http.Response('{}', 404);
        }),
      ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(
            value: AppController(preferences),
          ),
          Provider<RouterSetupRepository>.value(value: repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const ConnectRouterPage(
            siteName: 'Mikocheni',
            existingRouterId: 'router-001',
            existingRouterName: 'Router 01H',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Checking router setup'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    expect(fetched, 1);
    expect(posted, 0);
    expect(find.text('We can reach your router'), findsOneWidget);
  });

  testWidgets(
    'router checks show unstarted and unverified evidence distinctly',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final preferences = await SharedPreferences.getInstance();
      final requestedKinds = <String>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            if (request.url.path ==
                '/api/v1/owner/routers/router-001/connection') {
              return http.Response(
                jsonEncode({'router_id': 'router-001', 'configured': true}),
                200,
              );
            }
            if (request.url.path ==
                '/api/v1/owner/routers/router-001/verifications') {
              return http.Response(
                jsonEncode({
                  'data': [],
                  'meta': {'last_page': 1},
                }),
                200,
              );
            }
            if (request.url.path.contains('/verifications/')) {
              final kind = request.url.path.split('/').last;
              requestedKinds.add(kind);
              return http.Response(
                jsonEncode({
                  'verification_id': 'check-${requestedKinds.length}',
                  'status': kind == 'private-reachability'
                      ? 'PASSED'
                      : 'UNVERIFIED',
                  'safe_summary': 'Test-only verification response.',
                }),
                201,
              );
            }
            return http.Response('{}', 404);
          }),
        ),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppController>.value(
              value: AppController(preferences),
            ),
            Provider<RouterSetupRepository>.value(value: repository),
          ],
          child: MaterialApp(
            theme: WashaSpotTheme.light(),
            home: const ConnectRouterPage(
              siteName: 'Mikocheni',
              existingRouterId: 'router-001',
              existingRouterName: 'Router 01H',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 4 · Mikocheni · Router 01H'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Check router connection'),
      );
      await tester.pumpAndSettle();
      expect(requestedKinds, ['private-reachability']);
      expect(find.text('We can reach your router'), findsOneWidget);
      expect(find.text('Run guest Wi-Fi test'), findsOneWidget);

      await tester.tap(
        find.widgetWithText(FilledButton, 'Run guest Wi-Fi test'),
      );
      await tester.pumpAndSettle();
      expect(requestedKinds, ['private-reachability', 'guest-sign-in']);
      expect(
        find.text('Not verified; no successful test evidence'),
        findsOneWidget,
      );
      expect(find.text('Run next check'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Run next check'));
      await tester.pumpAndSettle();
      expect(requestedKinds, [
        'private-reachability',
        'guest-sign-in',
        'accounting',
      ]);
      expect(
        find.text('Not verified; no successful test evidence'),
        findsNWidgets(2),
      );
      expect(find.text('Retry check'), findsOneWidget);
      expect(find.text('Mikocheni · Router 01H'), findsOneWidget);
      expect(find.text('Router setup verified'), findsNothing);
    },
  );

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
    await tester.enterText(
      find.byType(TextFormField).first,
      'owner@example.test',
    );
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
    final requests = <http.Request>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'registration_id': 'registration-001',
              'owner_id': 'owner-001',
              'membership_id': 'membership-001',
              'business_name': 'Mikocheni Wi-Fi',
              'email': 'test-owner@example.test',
              'subscription': {
                'status': 'PENDING',
                'price_amount': 15000,
                'currency': 'TZS',
                'billing_interval': 'MONTHLY',
                'valid_until': null,
              },
              'invoice': {
                'invoice_id': 'invoice-001',
                'status': 'PENDING',
                'amount': 15000,
                'currency': 'TZS',
                'billing_interval': 'MONTHLY',
              },
              'next_step': 'SIGN_IN_FOR_EMAIL_MFA_THEN_REQUEST_PAYMENT',
            }),
            201,
          );
        }),
      ),
    );
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(preferences),
        authRepository: repository,
        dashboardRepository: repository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create a business account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your business'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Owner name'), findsOneWidget);
    expect(find.text('Country and time zone'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Mikocheni Wi-Fi');
    await tester.enterText(fields.at(1), 'Example Owner');
    await tester.enterText(fields.at(2), 'test-owner@example.test');
    await tester.enterText(fields.at(3), 'safe-test-pass-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Create business'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Business created'), findsOneWidget);
    expect(find.text('test-owner@example.test'), findsOneWidget);
    expect(requests, hasLength(1));
    expect(requests.first.url.path, '/api/v1/owner/business-registrations');
    expect(requests.first.headers['authorization'], isNull);
    expect(
      requests.first.headers.entries.any(
        (entry) =>
            entry.key.toLowerCase() == 'idempotency-key' &&
            entry.value.isNotEmpty,
      ),
      isTrue,
    );
    final body = jsonDecode(requests.first.body) as Map<String, dynamic>;
    expect(body['business_name'], 'Mikocheni Wi-Fi');
    expect(body['owner_name'], 'Example Owner');
    expect(body['country_code'], 'TZ');
    expect(body['time_zone'], 'Africa/Dar_es_Salaam');
    expect(body.containsKey('phone'), isFalse);
  });

  testWidgets(
    'new owner signs in after signup and sees payment-locked dashboard',
    (tester) async {
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        createOwnerApp(
          appController: AppController(preferences),
          fixtureRepository: const FixtureOwnerRepository(
            subscriptionStatus: 'PENDING',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create a business account'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Mikocheni Wi-Fi');
      await tester.enterText(fields.at(1), 'Example Owner');
      await tester.enterText(fields.at(2), 'new-owner@example.test');
      await tester.enterText(fields.at(3), 'safe-test-pass-123');
      await tester.tap(find.widgetWithText(FilledButton, 'Create business'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('Business created'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).last,
        'safe-test-pass-123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text('Verify it’s you'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Verify and sign in'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Management access is locked'), findsOneWidget);
      expect(find.text('Renew subscription'), findsOneWidget);
      expect(find.text('Create vouchers'), findsNothing);
      await tester.tap(find.text('Sites').last);
      await tester.pumpAndSettle();
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Renew subscription'), findsOneWidget);
    },
  );

  testWidgets('password recovery confirms request without a fake reset link', (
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
    await tester.enterText(
      find.byType(TextFormField).first,
      'owner@example.test',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);

    expect(find.text('Open reset link · Preview'), findsNothing);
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
        fixtureRepository: const FixtureOwnerRepository(
          subscriptionStatus: 'EXPIRED',
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Renew subscription'), findsOneWidget);
    expect(find.text('Create vouchers'), findsNothing);
    expect(find.text('Sales by site'), findsNothing);
    expect(find.text('Management access is locked'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Renew subscription'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Networks · Owner app access'), findsOneWidget);
    expect(find.text('Mobile money phone number'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -220));
    await tester.pumpAndSettle();
    expect(find.textContaining('Never share your PIN'), findsOneWidget);
    expect(find.textContaining('server confirms payment'), findsOneWidget);
    expect(find.text('Show confirmed'), findsNothing);
    expect(find.text('Show failed'), findsNothing);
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
    await tester.tap(find.widgetWithText(FilledButton, 'Review subscription'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'View invoices'));
    await tester.pumpAndSettle();
    expect(find.text('Renewal invoices'), findsOneWidget);
    await tester.tap(find.textContaining('fixture-invoice-025'));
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
    final savingSites = _SavingSitesFixture();

    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: savingSites,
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
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a location name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Mikocheni');
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a guest Wi-Fi name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'Venue Wi-Fi');
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();

    expect(find.text('Locations'), findsOneWidget);
    expect(find.text('Mikocheni'), findsWidgets);
    expect(savingSites.fetchCount, greaterThanOrEqualTo(2));
    expect(find.text('Create your first Wi-Fi pass'), findsNothing);
  });

  testWidgets('owner can register and verify a router from site details', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final routerFixture = _ManualPairingFixture();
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
        fixtureRepository: routerFixture,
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
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Register and continue'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enter a router label and model.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Router 04');
    await tester.enterText(find.byType(TextField).at(1), 'hAP ax2');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Register and continue'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open installer instructions'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Continue to authorized setup'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Connect router automatically'), findsOneWidget);
    await tester.tap(find.text('Enter connection manually'));
    await tester.pumpAndSettle();
    expect(find.text('Router connection settings'), findsOneWidget);
    final connectionFields = find.descendant(
      of: find.byType(RouterConnectionSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(connectionFields.at(0), 'TEST-ROUTER');
    await tester.enterText(
      connectionFields.at(1),
      'TU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU0=',
    );
    await tester.enterText(connectionFields.at(2), '10.77.0.2');
    await tester.enterText(connectionFields.at(3), 'monitor');
    await tester.enterText(connectionFields.at(4), 'test-only-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Save connection'));
    await tester.pumpAndSettle();
    expect(find.text('Pairing received'), findsOneWidget);
    expect(find.text('Verify router identity'), findsNothing);
    routerFixture.peerInstalled = true;
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Verify router identity'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Check router connection'),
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
    expect(find.text('Not checked yet'), findsNWidgets(2));
    await tester.tap(
      find.widgetWithText(FilledButton, 'Refresh check results'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Router setup verified'), findsNothing);
    expect(
      find.text('Waiting for the test session to report.'),
      findsOneWidget,
    );
    expect(find.text('Not checked yet'), findsNWidgets(2));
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
        find.text('2 routers · 1 registered AP · 32 sessions'),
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
      await tester.tap(
        find.widgetWithText(FilledButton, 'Add router or access point'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add a device'), findsOneWidget);
      expect(find.text('Mikocheni · Choose a device type'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Add a device'), findsNothing);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Add router or access point'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      expect(find.text('Add a device'), findsNothing);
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
    expect(find.text('No measurements in this range'), findsOneWidget);
  });

  testWidgets(
    'access point setup saves a registered AP and returns to its location',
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
      await tester.tap(find.text('Mikocheni').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Add router or access point'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Access point').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Device label'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Lobby access point');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MikroTik RouterOS access point').last);
      await tester.pumpAndSettle();
      expect(find.text('Save and check support'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Save and check support'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Access point added'), findsOneWidget);
      expect(find.text('Monitoring not available yet'), findsOneWidget);
      await tester.tap(find.text('Back to location'));
      await tester.pumpAndSettle();
      expect(find.text('Mikocheni'), findsWidgets);
    },
  );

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
    expect(find.textContaining('Guest session G-104'), findsOneWidget);
    expect(find.text('Guest #104'), findsNothing);
    expect(
      find.textContaining('Sessions are reported for this location'),
      findsOneWidget,
    );
    await tester.tap(find.textContaining('Guest session G-104'));
    await tester.pumpAndSettle();
    expect(find.text('Active session'), findsOneWidget);
    expect(find.text('Access method'), findsOneWidget);
    await tester.tap(find.text('Back to active customers'));
    await tester.pumpAndSettle();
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
      find.widgetWithText(FilledButton, 'Verify identity and authorize'),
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
    await tester.tap(find.text('View action history'));
    await tester.pumpAndSettle();
    final request = find.textContaining('DEMO-ACT-044');
    await tester.ensureVisible(request);
    await tester.tap(request);
    await tester.pumpAndSettle();
    expect(find.textContaining('DEMO-ACT-044'), findsWidgets);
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
    expect(
      find.text(
        'Router status and connected-user data are not available from the owner API yet.',
      ),
      findsOneWidget,
    );
    expect(find.text('Check router status'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check router status'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Router status and connected-user data'),
      findsAtLeastNWidgets(1),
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
      expect(find.text('24-hour Wi-Fi pass'), findsOneWidget);
      expect(
        find.text('Voucher or online payment · Standard bandwidth'),
        findsOneWidget,
      );
      expect(
        find.text('24 hours from first successful sign-in'),
        findsOneWidget,
      );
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
      expect(find.text('Deployment unavailable'), findsOneWidget);
      await tester.tap(find.text('Back to profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View policy history'));
      await tester.pumpAndSettle();
      expect(find.text('Verification pending'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
      await tester.pumpAndSettle();
      expect(find.text('Verification pending'), findsOneWidget);
    },
  );

  testWidgets(
    'voucher batches read issued codes and keep unavailable issuance gated',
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
      await tester.tap(find.text('Create vouchers'));
      await tester.pumpAndSettle();
      expect(find.text('Review and generate'), findsOneWidget);
      await tester.tap(find.text('Review and generate'));
      await tester.pumpAndSettle();
      expect(find.text('DEMO-ONLY'), findsOneWidget);
      await tester.tap(find.text('Generate 100 vouchers'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('private voucher provisioner'),
        findsOneWidget,
      );
      await tester.tap(find.text('Back to batch details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekday batch'));
      await tester.pumpAndSettle();
      expect(find.textContaining('fixture-batch-001 ready'), findsOneWidget);
      await tester.tap(find.text('Print or export batch'));
      await tester.pumpAndSettle();
      expect(find.text('100 issued'), findsOneWidget);
      await tester.tap(find.text('100 issued'));
      await tester.pumpAndSettle();
      expect(find.text('FIXTURE-1'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print or export existing batch'));
      await tester.pumpAndSettle();
      expect(find.text('Print preview'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Download printable PDF'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Export status: READY'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review revocation of unused codes'));
      await tester.pumpAndSettle();
      expect(find.text('Revoke unused codes?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm revocation'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Revocation request is pending'),
        findsOneWidget,
      );
      expect(find.text('69 unused codes were revoked.'), findsNothing);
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
        find.widgetWithText(FilledButton, 'View and reconcile payments'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Order 104').first);
      await tester.pumpAndSettle();
      expect(find.text('Pending provider confirmation'), findsOneWidget);
      expect(find.textContaining('TZS 2,000'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reports and exports').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Generate report'));
      await tester.pumpAndSettle();
      expect(find.text('Preparing report'), findsWidgets);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Check export status'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Report ready'), findsWidgets);
      await tester.tap(find.text('Back to reports'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resellers and agents').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Invite reseller or agent'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'agent@example.test');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mikocheni').last);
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
      await tester.tap(find.text('Suspend agent'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This changes the agent account status. Existing sales history remains available.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This changes the agent account status. Existing sales history remains available.',
        ),
        findsNothing,
      );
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
        find.widgetWithText(FilledButton, 'Preview with test data'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Publish version'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'View published versions'),
      );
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
    expect(find.text('sales.reports.read'), findsOneWidget);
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

  testWidgets('Add location remains usable with a small phone keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetViewInsets();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final preferences = await SharedPreferences.getInstance();
    final appController = AppController(preferences)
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
        appController: appController,
        fixtureRepository: const FixtureOwnerRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add location'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Save location'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Guest Wi-Fi name'), findsOneWidget);
  });

  testWidgets('Site details retries denied read and uses the API site name', (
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
      )
      ..setSubscriptionStatus('ACTIVE');
    final repository = _RetrySiteFixture();
    await tester.pumpWidget(
      createOwnerApp(
        appController: appController,
        fixtureRepository: repository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Old Venue'));
    await tester.pumpAndSettle();
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Add router or access point'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Actual Venue'), findsOneWidget);
    expect(
      find.text('No routers registered at this location yet.'),
      findsOneWidget,
    );
    expect(find.text('Access point inventory is unavailable.'), findsOneWidget);
    expect(repository.detailReads, 2);
  });

  testWidgets('Site details and chooser fit a small phone in four variants', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final language in ['en', 'sw']) {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final appController = AppController(preferences)
          ..signIn(
            const OwnerProfile(
              businessName: 'Demo Networks',
              email: 'owner@example.test',
              initials: 'DN',
            ),
          )
          ..setSubscriptionStatus('ACTIVE');
        await appController.setThemeMode(mode);
        await appController.setLanguageCode(language);
        await tester.pumpWidget(
          createOwnerApp(
            appController: appController,
            fixtureRepository: const FixtureOwnerRepository(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(language == 'en' ? 'Sites' : 'Maeneo').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mikocheni').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            language == 'en'
                ? 'Add router or access point'
                : 'Ongeza ruta au kifaa cha AP',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text(language == 'en' ? 'Add a device' : 'Ongeza kifaa'),
          findsOneWidget,
        );
      }
    }
  });
}

class _ManualPairingFixture extends FixtureOwnerRepository {
  bool saved = false;
  bool peerInstalled = false;

  @override
  Future<RouterConnection> configureRouterConnection({
    required String routerId,
    required String managementIp,
    required String username,
    required String password,
    required String serialNumber,
    String? wireguardPublicKey,
  }) async {
    saved = true;
    return RouterConnection(
      routerId: routerId,
      configured: true,
      managementIp: managementIp,
      username: username,
      serialNumber: serialNumber,
      wireguardPublicKey: wireguardPublicKey,
      peerStatus: 'MANUAL_CLAIMED',
    );
  }

  @override
  Future<RouterOnboarding> fetchRouterOnboarding(String routerId) async =>
      RouterOnboarding(
        routerId: routerId,
        status: !saved
            ? 'NOT_STARTED'
            : peerInstalled
            ? 'PEER_INSTALLED'
            : 'MANUAL_CLAIMED',
        connectionConfigured: saved,
      );
}

class _SavingSitesFixture extends FixtureOwnerRepository {
  _SavingSitesFixture() : super(setupComplete: false);

  final List<OwnerSite> savedSites = [];
  int fetchCount = 0;

  @override
  Future<List<OwnerSite>> fetchSites() async {
    fetchCount++;
    return List<OwnerSite>.of(savedSites);
  }

  @override
  Future<OwnerSite> createSite({
    required String name,
    required String timeZone,
    String? guestWifiName,
    String? address,
    required String idempotencyKey,
  }) async {
    final site = OwnerSite(
      siteId: 'new-site-1',
      name: name,
      status: 'ACTIVE',
      timeZone: timeZone,
      guestWifiName: guestWifiName,
      routerCount: 0,
      onlineRouterCount: 0,
      activeSessionCount: 0,
    );
    savedSites.add(site);
    return site;
  }
}

class _RetrySiteFixture extends FixtureOwnerRepository {
  int detailReads = 0;

  @override
  Future<List<OwnerSite>> fetchSites() async => const [
    OwnerSite(
      siteId: 'site-retry',
      name: 'Old Venue',
      status: 'ACTIVE',
      timeZone: 'Africa/Dar_es_Salaam',
    ),
  ];

  @override
  Future<OwnerSite> fetchSite(String siteId) async {
    detailReads++;
    if (detailReads == 1) {
      throw const OwnerRepositoryException('permissionDenied');
    }
    return const OwnerSite(
      siteId: 'site-retry',
      name: 'Actual Venue',
      status: 'ACTIVE',
      timeZone: 'Africa/Dar_es_Salaam',
      routerCount: 0,
      onlineRouterCount: 0,
      routers: [],
    );
  }
}
