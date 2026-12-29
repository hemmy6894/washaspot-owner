import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/app_strings.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/auth/auth_controller.dart';
import 'package:washaspot_owner/features/auth/pages/accept_invitation_page.dart';
import 'package:washaspot_owner/features/auth/pages/create_business_page.dart';
import 'package:washaspot_owner/features/auth/pages/request_password_reset_page.dart';
import 'package:washaspot_owner/features/auth/pages/reset_password_page.dart';
import 'package:washaspot_owner/features/auth/pages/sign_in_page.dart';

import 'support/auth_controls.dart';

class _AuthFixture extends FixtureOwnerRepository {
  Completer<void> response = Completer<void>();
  final requests = <(String, String?)>[];
  final registrationKeys = <String>[];
  int signOuts = 0;
  final login = Completer<SignInResult>();

  @override
  Future<SignInResult> startSignIn({
    required String email,
    required String password,
    String? ownerId,
  }) => login.future;

  @override
  Future<void> acceptInvitation({required String token, String? newPassword}) {
    requests.add((token, newPassword));
    return response.future;
  }

  @override
  Future<void> completePasswordRecovery({
    required String token,
    required String newPassword,
    required String confirmation,
  }) {
    expect(newPassword, confirmation);
    requests.add((token, newPassword));
    return response.future;
  }

  @override
  Future<BusinessRegistrationResult> registerBusiness({
    required String businessName,
    required String ownerName,
    required String email,
    required String password,
    required String countryCode,
    required String timeZone,
    required String idempotencyKey,
  }) async {
    registrationKeys.add(idempotencyKey);
    await response.future;
    throw const OwnerRepositoryException('invalidEmail');
  }

  @override
  Future<void> signOut() async {
    signOuts++;
  }
}

Future<AppController> _open(
  WidgetTester tester,
  _AuthFixture repo,
  Widget page, {
  String language = 'en',
  bool dark = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 660);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'owner_language': language});
  final app = AppController(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: app),
        Provider<AuthRepository>.value(value: repo),
        ChangeNotifierProvider(create: (_) => SignInController(repo)),
      ],
      child: MaterialApp(
        theme: dark ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(AppBar), findsNothing);
  expect(tester.takeException(), isNull);
  return app;
}

// Capture route changes without navigating the Chrome test runner's iframe.
List<MethodCall> _recordNavigation(WidgetTester tester) {
  final messages = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.navigation, (call) async {
    if (call.method == 'routeInformationUpdated') messages.add(call);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.navigation, null),
  );
  return messages;
}

void main() {
  final fields = find.byType(TextFormField);
  Finder button(String label) => find.widgetWithText(FilledButton, label);
  testWidgets('direct sign-in loads the owner without asking for a code', (
    tester,
  ) async {
    final repo = _AuthFixture();
    final app = await _open(tester, repo, const SignInPage());
    await tester.enterText(fields.first, 'account@example.test');
    await tester.enterText(fields.last, 'example-password');
    await tapAuthControl(tester, button('Sign in'));
    await tester.pump();
    expect(app.owner, isNull);
    const owner = OwnerProfile(
      businessName: 'Test shop',
      email: 'account@example.test',
      initials: 'TS',
    );
    repo.login.complete(const SignedIn(owner));
    await tester.pumpAndSettle();
    expect(app.owner, same(owner));
    expect(find.text('Verify it’s you'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'sw']) {
    for (final dark in [false, true]) {
      testWidgets('compact auth forms and keyboard in $language dark=$dark', (
        tester,
      ) async {
        final repo = _AuthFixture();
        final s = AppStrings(Locale(language));
        for (final (page, key) in <(Widget, String)>[
          (const SignInPage(), 'signIn'),
          (
            const SignInPage(
              challenge: SignInChallenge(
                maskedEmail: 'n•••i@example.com',
                challengeId: 'test',
              ),
            ),
            'verifyTitle',
          ),
          (const CreateBusinessPage(), 'createYourBusiness'),
          (const RequestPasswordResetPage(), 'forgotPasswordTitle'),
          (const ResetPasswordPage(token: 'reset'), 'setNewPassword'),
          (
            const AcceptInvitationPage(token: 'invite'),
            'acceptInvitationTitle',
          ),
        ]) {
          await _open(tester, repo, page, language: language, dark: dark);
          expect(find.text(s.text(key)), findsWidgets);
          tester.view.viewInsets = const FakeViewPadding(bottom: 260);
          await tester.pumpAndSettle();
          final action = find.byType(FilledButton).first;
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          tester.view.resetViewInsets();
          await tester.pumpWidget(const SizedBox.shrink());
        }
      });
    }
  }
  testWidgets('invalid input, waiting and rejected login stay on sign-in', (
    tester,
  ) async {
    final repo = _AuthFixture();
    final app = await _open(tester, repo, const SignInPage());
    await tapAuthControl(tester, button('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    await tester.enterText(fields.first, 'account@example.test');
    await tester.enterText(fields.last, 'example-password');
    await tapAuthControl(tester, button('Sign in'));
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    repo.login.completeError(
      const OwnerRepositoryException('invalidCredentials'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Check your email and password.'), findsOneWidget);
    expect(find.text('Verify it’s you'), findsNothing);
    expect(app.owner, isNull);
  });

  testWidgets(
    'registration validates, waits and keeps its retry key on failure',
    (tester) async {
      final repo = _AuthFixture();
      await _open(tester, repo, const CreateBusinessPage());
      final create = button('Create business');
      await tapAuthControl(tester, create);
      await tester.pumpAndSettle();
      expect(find.text('Enter a business name.'), findsOneWidget);
      expect(find.text('Enter the account owner’s name.'), findsOneWidget);
      expect(find.text('Use at least 12 characters.'), findsOneWidget);
      expect(repo.registrationKeys, isEmpty);
      for (final (i, v) in [
        'Example',
        'Owner',
        'owner@example.test',
        'example-password',
      ].indexed) {
        await tester.enterText(fields.at(i), v);
      }
      await tapAuthControl(tester, create);
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      repo.response.complete();
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Business created'), findsNothing);
      await tapAuthControl(tester, create);
      await tester.pumpAndSettle();
      expect(repo.registrationKeys, hasLength(2));
      expect(repo.registrationKeys.last, repo.registrationKeys.first);
    },
  );

  for (final invite in [true, false]) {
    final label = invite ? 'Accept invitation' : 'Save new password';
    final success = invite ? 'Invitation accepted' : 'Password updated';
    final error = invite ? 'invalidInvitationLink' : 'invalidRecoveryLink';
    Widget page(String? token) => invite
        ? AcceptInvitationPage(token: token)
        : ResetPasswordPage(token: token);
    testWidgets('$label with missing link makes no request', (tester) async {
      final repo = _AuthFixture();
      await _open(tester, repo, page(null));
      expect(
        find.text(const AppStrings(Locale('en')).text(error)),
        findsOneWidget,
      );
      if (invite) {
        expect(tester.widget<FilledButton>(button(label)).onPressed, isNull);
      } else {
        await tapAuthControl(tester, button(label));
        await tester.pumpAndSettle();
        expect(tester.widget<TextFormField>(fields.first).enabled, isFalse);
      }
      expect(repo.requests, isEmpty);
      expect(find.text(success), findsNothing);
    });
    testWidgets(
      '$label validates, handles rejection and waits for confirmation',
      (tester) async {
        final repo = _AuthFixture();
        final app = await _open(tester, repo, page('fixture'));
        final navigation = _recordNavigation(tester);
        await tester.enterText(fields.first, 'short');
        await tester.enterText(fields.last, 'different');
        await tapAuthControl(tester, button(label));
        await tester.pumpAndSettle();
        expect(find.text('Passwords must match.'), findsOneWidget);
        expect(repo.requests, isEmpty);
        if (!invite) {
          await tapAuthControl(tester, find.byTooltip('Show password'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField).first).obscureText,
            isFalse,
          );
          await tapAuthControl(tester, find.byTooltip('Hide password'));
          await tester.pumpAndSettle();
        }
        for (final field in [fields.first, fields.last]) {
          await tester.enterText(field, 'example-secret');
        }
        await tapAuthControl(tester, button(label));
        await tester.pump();
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        expect(find.text(success), findsNothing);
        expect(repo.requests, [('fixture', 'example-secret')]);
        repo.response.completeError(OwnerRepositoryException(error));
        await tester.pumpAndSettle();
        expect(
          find.text(const AppStrings(Locale('en')).text(error)),
          findsOneWidget,
        );
        expect(find.text(success), findsNothing);
        repo.response = Completer<void>();
        await tapAuthControl(tester, button(label));
        await tester.pump();
        expect(find.text(success), findsNothing);
        repo.response.complete();
        await tester.pumpAndSettle();
        expect(find.text(success), findsOneWidget);
        expect(fields, findsNothing);
        expect(app.owner, isNull);
        await tapAuthControl(tester, find.text('Back to sign in'));
        await tester.pumpAndSettle();
        expect(repo.signOuts, 1);
        expect(app.entryLinkConsumed, isTrue);
        expect(navigation.last.arguments['replace'], isTrue);
        expect(
          Uri.parse(navigation.last.arguments['uri'] as String).hasQuery,
          isFalse,
        );
      },
    );
  }
  testWidgets('existing user invitation never sends a new password', (
    tester,
  ) async {
    final repo = _AuthFixture();
    await _open(tester, repo, const AcceptInvitationPage(token: 'invited'));
    final navigation = _recordNavigation(tester);
    await tester.enterText(fields.first, 'unused-password');
    await tapAuthControl(tester, find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(fields, findsNothing);
    await tapAuthControl(tester, button('Accept invitation'));
    await tester.pump();
    expect(repo.requests, [('invited', null)]);
    repo.response.complete();
    await tester.pumpAndSettle();
    expect(find.text('Invitation accepted'), findsOneWidget);
    expect(navigation.single.arguments['replace'], isTrue);
  });
}
