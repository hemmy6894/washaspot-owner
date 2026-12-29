import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/auth/auth_controller.dart';
import 'package:washaspot_owner/features/auth/pages/sign_in_page.dart';

import 'support/auth_controls.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in ['en', 'sw']) {
    for (final theme in ['light', 'dark']) {
      testWidgets('sign-in and MFA render in $language $theme', (tester) async {
        SharedPreferences.setMockInitialValues({
          'owner_language': language,
          'owner_theme': theme,
        });
        await tester.pumpWidget(
          createOwnerApp(
            appController: AppController(await SharedPreferences.getInstance()),
            fixtureRepository: const FixtureOwnerRepository(),
          ),
        );
        expect(find.text(language == 'en' ? 'Sign in' : 'Ingia'), findsWidgets);
        expect(
          find.text(language == 'en' ? 'Email' : 'Barua pepe'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byType(TextFormField).first,
          'owner@example.test',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'fixture-password',
        );
        await tapAuthControl(
          tester,
          find.widgetWithText(
            FilledButton,
            language == 'en' ? 'Sign in' : 'Ingia',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'en' ? 'Verify it’s you' : 'Thibitisha kuwa ni wewe',
          ),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsOneWidget);
      });
    }
  }

  testWidgets('server-provided owner choices complete sign-in challenge', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          requests.add(request);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['owner_id'] == null) {
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 'OWNER_SELECTION_REQUIRED',
                  'message': 'Select an owner account.',
                  'details': {
                    'owner_ids': ['owner-01', 'owner-02'],
                    'owners': [
                      {
                        'owner_id': 'owner-01',
                        'business_name': 'First Business',
                      },
                      {
                        'owner_id': 'owner-02',
                        'business_name': 'Second Business',
                      },
                    ],
                  },
                },
              }),
              409,
            );
          }
          return http.Response(
            jsonEncode({
              'challenge_id': 'challenge-02',
              'delivery_method': 'EMAIL',
              'masked_destination': 'o***@example.test',
              'expires_at': DateTime.now()
                  .add(const Duration(minutes: 5))
                  .toUtc()
                  .toIso8601String(),
              'resend_after_seconds': 30,
            }),
            202,
          );
        }),
      ),
    );
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(await SharedPreferences.getInstance()),
        authRepository: repository,
        dashboardRepository: repository,
      ),
    );
    await tester.enterText(
      find.byType(TextFormField).first,
      'owner@example.test',
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'private-test-password',
    );
    await tapAuthControl(tester, find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(
      find.text('Choose the business you want to sign in to.'),
      findsOneWidget,
    );
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Second Business').last);
    await tester.pumpAndSettle();
    await tapAuthControl(tester, find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Verify it’s you'), findsOneWidget);
    expect(requests, hasLength(2));
    expect((jsonDecode(requests.last.body) as Map)['owner_id'], 'owner-02');
  });

  testWidgets('MFA accepts only six digits and respects resend cooldown', (
    tester,
  ) async {
    final repository = const FixtureOwnerRepository();
    final appController = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: appController),
          Provider<AuthRepository>.value(value: repository),
          ChangeNotifierProvider<SignInController>(
            create: (_) => SignInController(repository),
          ),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: SignInPage(
            challenge: SignInChallenge(
              challengeId: 'challenge-01',
              maskedEmail: 'o***@example.test',
              resendAfterSeconds: 30,
              expiresAt: DateTime.now().add(const Duration(minutes: 5)),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Resend in 30s'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '12a3456');
    await tester.pump();
    expect(
      find.byType(TextField).last.evaluate().single.widget,
      isA<TextField>().having(
        (field) => field.controller!.text,
        'code',
        '123456',
      ),
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Verify and sign in'),
          )
          .onPressed,
      isNotNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Resend in 30s'))
          .onPressed,
      isNull,
    );
    await tapAuthControl(tester, find.text('Back to sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('wrong code stays on MFA and resend replaces its challenge', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/auth/sign-in')) {
            return http.Response(
              jsonEncode({
                'challenge_id': 'challenge-01',
                'delivery_method': 'EMAIL',
                'masked_destination': 'o***@example.test',
                'expires_at': DateTime.now()
                    .add(const Duration(minutes: 5))
                    .toUtc()
                    .toIso8601String(),
                'resend_after_seconds': 0,
              }),
              202,
            );
          }
          if (request.url.path.endsWith('/auth/mfa/email/verify')) {
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 'MFA_CODE_INVALID',
                  'message': 'Incorrect code.',
                },
              }),
              422,
            );
          }
          if (request.url.path.endsWith('/auth/mfa/email/resend')) {
            return http.Response(
              jsonEncode({
                'challenge_id': 'challenge-02',
                'delivery_method': 'EMAIL',
                'masked_destination': 'o***@example.test',
                'expires_at': DateTime.now()
                    .add(const Duration(minutes: 5))
                    .toUtc()
                    .toIso8601String(),
                'resend_after_seconds': 30,
              }),
              202,
            );
          }
          return http.Response('{}', 404);
        }),
      ),
    );
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(await SharedPreferences.getInstance()),
        authRepository: repository,
        dashboardRepository: repository,
      ),
    );
    await tester.enterText(
      find.byType(TextFormField).first,
      'owner@example.test',
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'private-test-password',
    );
    await tapAuthControl(tester, find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pump();
    await tapAuthControl(
      tester,
      find.widgetWithText(FilledButton, 'Verify and sign in'),
    );
    await tester.pumpAndSettle();
    expect(find.text('That code is incorrect. Try again.'), findsOneWidget);
    expect(find.text('Verify it’s you'), findsOneWidget);
    await tapAuthControl(tester, find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(find.text('That code is incorrect. Try again.'), findsNothing);
    expect(find.text('Resend in 30s'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      isEmpty,
    );
    expect(
      (jsonDecode(requests.last.body) as Map)['challenge_id'],
      'challenge-01',
    );
  });

  testWidgets('expired challenge cannot be submitted', (tester) async {
    final repository = const FixtureOwnerRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(
            value: AppController(await SharedPreferences.getInstance()),
          ),
          Provider<AuthRepository>.value(value: repository),
          ChangeNotifierProvider<SignInController>(
            create: (_) => SignInController(repository),
          ),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.dark(),
          home: SignInPage(
            challenge: SignInChallenge(
              challengeId: 'expired-challenge',
              maskedEmail: 'o***@example.test',
              expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pump();
    expect(
      find.text('That code has expired. Request a new one.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Verify and sign in'),
          )
          .onPressed,
      isNull,
    );
  });
}
