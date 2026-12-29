import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/settings/pages/owner_settings_page.dart';
import 'package:washaspot_owner/features/settings/pages/business_settings_page.dart';
import 'package:washaspot_owner/features/settings/pages/roles_permissions_page.dart';
import 'package:washaspot_owner/features/settings/pages/audit_activity_page.dart';
import 'package:washaspot_owner/features/settings/pages/message_templates_page.dart';
import 'package:washaspot_owner/features/settings/pages/integrations_page.dart';
import 'package:washaspot_owner/features/settings/pages/business_branding_page.dart';
import 'package:washaspot_owner/features/settings/pages/template_editor_page.dart';
import 'package:washaspot_owner/features/settings/pages/template_versions_page.dart';
import 'package:washaspot_owner/features/settings/settings_screen.dart';

Future<void> _show(
  WidgetTester t,
  _Settings repo,
  Widget page, {
  bool sw = false,
  bool dark = false,
}) async {
  t.view.physicalSize = const Size(320, 680);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'owner_language': sw ? 'sw' : 'en'});
  final app = AppController(await SharedPreferences.getInstance())
    ..signIn(
      OwnerProfile(
        businessName: 'NJ Internet',
        email: 'nj@example.test',
        initials: 'NJ',
        roles: [repo.readOnly ? 'NETWORK_OPERATOR' : 'ACCOUNT_OWNER'],
      ),
    )
    ..setSubscriptionStatus('ACTIVE');
  await t.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        Provider<OwnerSettingsRepository>.value(value: repo),
        Provider<SiteRepository>.value(value: repo),
        Provider<AuthRepository>.value(value: repo),
      ],
      child: MaterialApp(
        theme: dark ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: Scaffold(body: page),
        key: UniqueKey(),
      ),
    ),
  );
  if (repo.wait == null) await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String text) async {
  final f = find.text(text).last;
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

typedef Row = Map<String, Object?>;

class _Settings extends FixtureOwnerRepository {
  int exits = 0;
  @override
  Future<void> signOut() async {
    exits++;
    if (fail) throw const OwnerRepositoryException('offline');
  }

  bool readOnly = false, empty = false, stale = false, fail = false;
  Completer<void>? wait;
  String? problem;
  String? saved;
  final keys = <String>[];
  @override
  Future<List<Row>> fetchMembers() async {
    await wait?.future;
    if (problem != null) throw OwnerRepositoryException(problem!);
    return empty
        ? []
        : [
            {
              'email': 'first@example.test',
              'member_id': 'a',
              'roles': ['ACCOUNT_OWNER'],
              'status': 'ACTIVE',
            },
            ...await super.fetchMembers(),
          ];
  }

  @override
  Future<Row> updateMember({
    required String memberId,
    required List<String> roles,
    String? status,
  }) async {
    expect(status, isNull);
    saved = memberId;
    return {
      'member_id': stale ? 'a' : memberId,
      'status': 'ACTIVE',
      'roles': roles,
    };
  }

  @override
  Future<Row> inviteMember({
    required String idempotencyKey,
    required String email,
    required List<String> roles,
  }) async {
    keys.add(idempotencyKey);
    if (fail) throw const OwnerRepositoryException('offline');
    return super.inviteMember(
      idempotencyKey: idempotencyKey,
      email: email,
      roles: roles,
    );
  }

  @override
  Future<List<OwnerSite>> fetchSites() async => empty
      ? []
      : [
          for (final name in ['Sinza', 'Mwenge'])
            OwnerSite(
              siteId: name,
              name: name,
              status: 'ACTIVE',
              timeZone: 'Africa/Dar_es_Salaam',
            ),
        ];
  @override
  Future<Row> previewGuestPortal({
    required String siteId,
    required String locale,
    required String version,
  }) async {
    saved = siteId;
    return {
      ...await super.previewGuestPortal(
        siteId: siteId,
        locale: locale,
        version: version,
      ),
      'site_id': stale ? 'wrong' : siteId,
      if (readOnly) 'branding': await fetchBranding(siteId),
    };
  }

  @override
  Future<Row> previewTemplate({
    required String templateId,
    required Map<String, String> variables,
  }) async => {
    ...await super.previewTemplate(
      templateId: templateId,
      variables: variables,
    ),
    if (stale) 'version_id': 'older',
  };
  @override
  Future<Row> publishTemplate({
    required String templateId,
    required String draftVersionId,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    if (fail) return {'status': 'PENDING'};
    return super.publishTemplate(
      templateId: templateId,
      draftVersionId: draftVersionId,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<List<Row>> fetchAuditEvents() async =>
      empty ? [] : await super.fetchAuditEvents();
  @override
  Future<List<Row>> fetchIntegrations() async =>
      empty ? [] : await super.fetchIntegrations();
  @override
  Future<List<Row>> fetchTemplates() async =>
      empty ? [] : await super.fetchTemplates();
}

void main() {
  for (final failed in [false, true]) {
    testWidgets('Sign out clears local session with remote error=$failed', (
      t,
    ) async {
      final repo = _Settings()..fail = failed;
      await _show(
        t,
        repo,
        Builder(
          builder: (context) => context.watch<AppController>().owner == null
              ? const Text('Signed out')
              : const OwnerSettingsPage(),
        ),
      );

      final app = t
          .element(find.byType(OwnerSettingsPage))
          .read<AppController>();
      expect(app.owner, isNotNull);
      await tap(t, 'Sign out');
      expect(repo.exits, 1);
      expect(find.text('Signed out'), findsOneWidget);
      expect(app.owner, isNull);
      expect(
        find.text('Sign-out was not confirmed.'),
        failed ? findsOneWidget : findsNothing,
      );
    });
  }
  testWidgets('Audit filter and read-only event', (t) async {
    await _show(t, _Settings(), const AuditActivityPage());
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await tap(t, 'Guest Wi-Fi paused');
    await tap(t, 'Guest Wi-Fi paused');
    expect(find.text('This record is read-only.'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Save changes'), findsNothing);
  });
  testWidgets('Messaging history opens from the chosen editor without saving', (
    t,
  ) async {
    final r = _Settings();
    await _show(t, r, const MessageTemplatesPage());
    await tap(t, 'Pass receipt');
    await tap(t, 'Version history');
    expect(find.text('Version 3'), findsOneWidget);
    expect(r.keys, isEmpty);
    await t.pageBack();
    await t.pumpAndSettle();
    await tap(t, 'Cancel');
    expect(find.text('Message templates'), findsOneWidget);
  });

  for (final sw in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets('Settings phone width sw=$sw dark=$dark', (t) async {
        final repo = _Settings();
        for (final page in [
          const OwnerSettingsPage(),
          const SettingsScreen(),
          const BusinessSettingsPage(),
          const RolesPermissionsPage(),
          const AuditActivityPage(),
          const MessageTemplatesPage(),
          const TemplateEditorPage(
            template: {
              'name': 'Welcome',
              'channel': 'EMAIL',
              'subject': 'Welcome',
              'template_id': 'e',
              'body': 'Welcome',
              'draft_version_id': 'v2',
            },
          ),
          const TemplateVersionsPage(
            templateId: 't',
            name: 'Welcome',
            channel: 'SMS',
          ),
          const IntegrationsPage(),
          const BusinessBrandingPage(),
        ]) {
          await _show(t, repo, page, sw: sw, dark: dark);
          expect(t.takeException(), isNull);
          expect(find.text('Could not load settings'), findsNothing);
        }
        await tap(t, sw ? 'Hariri mwonekano' : 'Edit branding');
        await tap(t, sw ? 'Hifadhi rasimu' : 'Save draft');
        expect(
          find.text(sw ? 'Hakiki tovuti' : 'Portal preview'),
          findsOneWidget,
        );
        await tap(t, sw ? 'Chapisha' : 'Publish');
        await tap(t, sw ? 'Ghairi' : 'Cancel');
        expect(
          find.text(sw ? 'Hakiki tovuti' : 'Portal preview'),
          findsOneWidget,
        );
      });
    }
  }
  testWidgets('Loading then retry and denied access', (t) async {
    final repo = _Settings()
      ..wait = Completer<void>()
      ..problem = 'offline';
    await _show(t, repo, const RolesPermissionsPage());
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    repo.wait!.complete();
    await t.pumpAndSettle();
    repo.problem = 'permissionDenied';
    await tap(t, 'Try again');
    expect(find.text('Access restricted'), findsOneWidget);
    expect(find.text('Invite a member'), findsNothing);
  });
  testWidgets('empty lists, locations and templates', (t) async {
    final r = _Settings()..empty = true;
    for (final p in [
      const RolesPermissionsPage(),
      const AuditActivityPage(),
      const IntegrationsPage(),
    ]) {
      await _show(t, r, p);
      expect(find.text('Nothing here yet'), findsOneWidget);
    }
    await _show(t, r, const BusinessBrandingPage());
    expect(find.text('Add a location first.'), findsOneWidget);
    await _show(t, r, const MessageTemplatesPage());
    expect(find.text('No templates yet'), findsOneWidget);
  });
  testWidgets('Selected member, cancellation and mismatched reply', (t) async {
    final r = _Settings()..stale = true;
    await _show(t, r, const RolesPermissionsPage());
    await tap(t, 'staff@example.test');
    await tap(t, 'Network operator');
    await tap(t, 'Review changes');
    await tap(t, 'Cancel');
    expect(r.saved, isNull);
    await tap(t, 'Review changes');
    await tap(t, 'Save changes');
    expect(r.saved, 'fixture-member-001');
    expect(find.text('Roles updated'), findsNothing);
  });
  testWidgets('Invitation retries reuse key and only report pending', (
    t,
  ) async {
    final r = _Settings()..fail = true;
    await _show(t, r, const RolesPermissionsPage());
    await tap(t, 'Invite a member');
    await t.enterText(find.byType(TextField), 'new@example.test');
    await tap(t, 'Sales agent');
    for (final fail in [true, false]) {
      r.fail = fail;
      await tap(t, 'Review changes');
      await tap(t, 'Send invitation');
    }
    expect(r.keys.length, 2);
    expect(r.keys.first, r.keys.last);
    expect(find.text('Invitation pending'), findsOneWidget);
  });
  testWidgets('Reject stale message preview and pending publication', (
    t,
  ) async {
    final r = _Settings()
      ..stale = true
      ..fail = true;
    await _show(t, r, const MessageTemplatesPage());
    await tap(t, 'Pass receipt');
    await tap(t, 'Save draft');
    expect(find.text('Publish'), findsNothing);
    r.stale = false;
    await tap(t, 'Save draft');
    for (final fail in [true, false]) {
      r.fail = fail;
      await tap(t, 'Publish');
      await tap(t, 'Publish');
      expect(find.text('Published'), fail ? findsNothing : findsOneWidget);
    }
    expect(r.keys.length, 2);
    expect(r.keys.first, r.keys.last);
  });
  testWidgets('Selected site, invalid colour and cross-site preview', (
    t,
  ) async {
    final r = _Settings()..stale = true;
    await _show(t, r, const BusinessBrandingPage());
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await tap(t, 'Mwenge');
    await tap(t, 'Edit branding');
    await t.enterText(find.byType(TextField).at(1), 'bad');
    await tap(t, 'Save draft');
    expect(r.saved, isNull);
    await t.enterText(find.byType(TextField).at(1), '#00675E');
    await tap(t, 'Save draft');
    expect(r.saved, 'Mwenge');
    expect(find.text('Publish'), findsNothing);
  });
  testWidgets('Operator can preview without editing or publishing', (t) async {
    final r = _Settings()..readOnly = true;
    await _show(t, r, const BusinessBrandingPage());
    expect(find.text('Edit branding'), findsNothing);
    await tap(t, 'Preview');
    expect(find.text('Portal preview'), findsOneWidget);
    expect(find.text('Publish'), findsNothing);
  });
  testWidgets('Appearance and language persist', (t) async {
    await _show(t, _Settings(), const SettingsScreen());
    await tap(t, 'Dark');
    await tap(t, 'Kiswahili');
    final app = AppController(await SharedPreferences.getInstance());
    expect(app.themeMode, ThemeMode.dark);
    expect(app.languageCode, 'sw');
  });
}
