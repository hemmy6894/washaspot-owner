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
  List<String>? roles,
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
        countryCode: 'TZ',
        timezone: 'Africa/Dar_es_Salaam',
        roles: roles ?? [repo.readOnly ? 'NETWORK_OPERATOR' : 'ACCOUNT_OWNER'],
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
  bool invited = false, conflict = false;
  int reads = 0;
  List<String>? reviewed;
  String? reviewedStatus;
  Completer<void>? wait;
  String? problem;
  String? saved;
  final keys = <String>[];
  @override
  Future<List<Row>> fetchMembers() async {
    reads++;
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
            for (final m in await super.fetchMembers())
              {...m, if (invited) 'status': 'INVITED'},
          ];
  }

  @override
  Future<Row> updateMember({
    required String memberId,
    required List<String> roles,
    List<String>? expectedRoles,
    String? expectedStatus,
    String? status,
  }) async {
    expect(status, isNull);
    reviewed = expectedRoles;
    reviewedStatus = expectedStatus;
    if (conflict) {
      throw const OwnerRepositoryException(
        'conflict',
        apiCode: 'MEMBER_CHANGED',
      );
    }
    saved = memberId;
    return {
      'member_id': stale ? 'a' : memberId,
      'status': invited ? 'INVITED' : 'ACTIVE',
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
  Future<List<Row>> fetchAuditEvents({String? period}) async {
    lastPeriod = period;
    if (empty) return [];
    if (period != null) {
      return [
        {
          'action': 'member.permissions_updated',
          'member_name': 'Neema',
          'occurred_at': '2026-02-05T21:43:00Z',
          'local_time': '2026-02-06T00:43:00+03:00',
          'business_date': '2026-02-06',
          'safe_before': {
            'roles': ['SALES_AGENT'],
            'status': 'ACTIVE',
          },
          'safe_after': {
            'roles': ['NETWORK_OPERATOR'],
            'status': 'ACTIVE',
            'extra': 'never show',
          },
        },
      ];
    }
    return super.fetchAuditEvents(period: period);
  }

  String? lastPeriod;
  @override
  Future<List<Row>> fetchIntegrations() async =>
      empty ? [] : await super.fetchIntegrations();
  @override
  Future<List<Row>> fetchTemplates() async =>
      empty ? [] : await super.fetchTemplates();
}

class _Branding extends _Settings {
  Row? draft;
  bool wrongVersion = false, wrongReply = false;
  final locales = <String>[];
  @override
  Future<Row> updateBranding({
    required String siteId,
    required Row body,
  }) async {
    expect(body['expected_draft_version'], 2);
    expect(body.containsKey('expected_published_version'), isTrue);
    expect(body['expected_published_version'], isNull);
    if (conflict) {
      throw const OwnerRepositoryException(
        'conflict',
        apiCode: 'BRANDING_DRAFT_CONFLICT',
      );
    }
    return draft = await super.updateBranding(siteId: siteId, body: body);
  }

  @override
  Future<Row> previewGuestPortal({
    required String siteId,
    required String locale,
    required String version,
  }) async {
    locales.add(locale);
    return {
      'site_id': siteId,
      'locale': locale,
      'preview_only': true,
      'branding': {...draft!, if (wrongVersion) 'draft_version': 99},
      'packages': [
        {
          'site_id': siteId,
          'enabled': true,
          'display_title': locale == 'sw' ? 'Saa 24' : '24 hours',
          'price_amount': 1000,
          'currency': 'TZS',
        },
        {'site_id': 'other', 'enabled': true, 'name': 'Wrong location'},
      ],
    };
  }

  @override
  Future<Row> publishBranding({
    required String siteId,
    required int draftVersion,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    return super.publishBranding(
      siteId: siteId,
      draftVersion: wrongReply ? 99 : draftVersion,
      idempotencyKey: idempotencyKey,
    );
  }
}

class _LogoDraft extends _Branding {
  @override
  Future<Row> fetchBranding(String siteId) async => {
    ...await super.fetchBranding(siteId),
    'logo_asset_id': 'logo-1',
  };
}

class _Services extends _Settings {
  bool denied = true;
  @override
  Future<List<Row>> fetchIntegrations() async => [
    {
      'name': 'PalmPesa',
      'integration_id': 'g1',
      'guest_status': 'READY',
      'payment_confirmed': false,
      'scopes': ['guest.payments.request', 'guest.payments.status'],
    },
  ];
  @override
  Future<List<Row>> fetchIntegrationActivity({
    required String recordType,
    required String recordId,
  }) async {
    expect(recordType, 'guest_gateway');
    expect(recordId, 'g1');
    if (denied) throw const OwnerRepositoryException('permissionDenied');
    return [
      {
        'action': 'guest_gateway.connect',
        'local_time': '2026-12-29T11:20:00+03:00',
        'payload': 'private-value',
      },
    ];
  }
}

void main() {
  testWidgets('A missing logo is visible and removal only changes the draft', (
    t,
  ) async {
    final repo = _LogoDraft();
    await _show(t, repo, const BusinessBrandingPage());
    expect(find.byTooltip('Logo unavailable'), findsOneWidget);
    await tap(t, 'Edit branding');
    await tap(t, 'Remove logo');
    expect(find.text('Choose logo'), findsOneWidget);
    expect(repo.draft, isNull);
    await tap(t, 'Save draft');
    expect(repo.draft!.containsKey('logo_asset_id'), isTrue);
    expect(repo.draft!['logo_asset_id'], isNull);
    expect(find.text('Portal preview'), findsOneWidget);
    expect(repo.keys, isEmpty);
  });
  testWidgets('Branding keeps edits until explicit discard', (t) async {
    await _show(t, _Settings(), const BusinessBrandingPage());
    await tap(t, 'Edit branding');
    await t.enterText(find.byType(TextField).first, 'New name');
    await tap(t, 'Cancel');
    await tap(t, 'Cancel');
    expect(find.text('New name'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, 'Discard');
    expect(find.text('New name'), findsNothing);
    expect(find.text('Edit branding'), findsOneWidget);
  });
  testWidgets('Preview uses the selected locale, site and reviewed version', (
    t,
  ) async {
    final repo = _Branding()..wrongReply = true;
    await _show(t, repo, const BusinessBrandingPage());
    await tap(t, 'Edit branding');
    await t.enterText(find.byType(TextField).first, 'New name');
    await tap(t, 'Save draft');
    await tap(t, 'Kiswahili');
    expect(repo.locales, ['en', 'sw']);
    await t.drag(find.byType(ListView), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(find.text('Saa 24'), findsOneWidget);
    expect(find.text('TZS 1,000'), findsOneWidget);
    expect(find.text('Wrong location'), findsNothing);
    expect(find.text('Msimbo wa vocha'), findsOneWidget);
    await tap(t, 'Publish');
    await tap(t, 'Publish');
    expect(find.text('Branding published'), findsNothing);
    repo.wrongReply = false;
    await tap(t, 'Publish');
    await tap(t, 'Publish');
    expect(repo.keys.length, 2);
    expect(repo.keys.first, repo.keys.last);
    expect(find.text('Branding published'), findsOneWidget);
  });
  for (final conflict in [true, false]) {
    testWidgets('Stale branding cannot be published, conflict=$conflict', (
      t,
    ) async {
      final repo = _Branding()
        ..wrongVersion = true
        ..conflict = conflict;
      await _show(t, repo, const BusinessBrandingPage());
      await tap(t, 'Edit branding');
      await t.enterText(find.byType(TextField).first, 'New name');
      await tap(t, 'Save draft');
      expect(find.text('Publish'), findsNothing);
      expect(find.textContaining('The draft changed'), findsOneWidget);
      expect(repo.keys, isEmpty);
      expect(repo.locales, conflict ? isEmpty : ['en']);
    });
  }
  testWidgets('Service permissions remain visible when history is restricted', (
    t,
  ) async {
    final repo = _Services();
    await _show(t, repo, const IntegrationsPage());
    expect(find.text('Customer payments'), findsOneWidget);
    await tap(t, 'PalmPesa');
    expect(find.text('Payment requests'), findsOneWidget);
    expect(find.text('Awaiting first payment'), findsOneWidget);
    expect(find.text('Payment confirmed'), findsNothing);
    expect(find.text('Access restricted'), findsOneWidget);
    repo.denied = false;
    await t.tap(find.byIcon(Icons.refresh_rounded).last);
    await t.pumpAndSettle();
    expect(find.text('Account connected'), findsOneWidget);
    expect(find.textContaining('private-value'), findsNothing);
  });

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
  testWidgets(
    'business profile shows the account region and operator tools only',
    (t) async {
      final repo = _Settings()..readOnly = true;
      await _show(t, repo, const BusinessSettingsPage());
      expect(find.text('Tanzania'), findsOneWidget);
      expect(find.text('Africa/Dar es Salaam'), findsOneWidget);
      expect(find.text('Customer payments'), findsNothing);
      expect(find.text('Roles and permissions'), findsNothing);
      expect(find.text('Activity log'), findsOneWidget);
      expect(find.text('Integrations'), findsOneWidget);
      await _show(t, repo, const OwnerSettingsPage());
      expect(find.text('Activity log'), findsOneWidget);
      expect(find.text('Roles and permissions'), findsNothing);
      expect(find.text('Subscription'), findsNothing);
    },
  );

  testWidgets('Sales and unassigned accounts have no management links', (
    t,
  ) async {
    for (final roles in [
      <String>[],
      ['SALES_AGENT'],
    ]) {
      for (final page in [
        const OwnerSettingsPage(),
        const BusinessSettingsPage(),
      ]) {
        await _show(t, _Settings(), page, roles: roles);
        expect(find.text('Activity log'), findsNothing);
        expect(find.text('Roles and permissions'), findsNothing);
        expect(find.text('Integrations'), findsNothing);
        expect(find.text('Subscription'), findsNothing);
        expect(find.text('Customer payments'), findsNothing);
        expect(find.text('NJ Internet'), findsOneWidget);
      }
    }
  });

  testWidgets('Audit filters, business time, member search and safe changes', (
    t,
  ) async {
    final r = _Settings();
    await _show(t, r, const AuditActivityPage());
    await tap(t, 'Today');
    expect(r.lastPeriod, 'today');
    expect(find.text('Neema · 00:43'), findsOneWidget);
    await tap(t, 'Last 7 days');
    expect(r.lastPeriod, 'last_7_days');
    await t.enterText(find.byType(TextField), 'NEEMA');
    await t.pump();
    await tap(t, 'Roles updated');
    expect(find.text('Today · 00:43'), findsOneWidget);
    expect(find.text('Added role'), findsOneWidget);
    expect(find.text('Removed role'), findsOneWidget);
    expect(find.text('Active'), findsNothing);
    expect(find.text('never show'), findsNothing);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'other');
    await t.pump();
    await tap(t, 'Clear filters');
    expect(r.lastPeriod, isNull);
    expect(find.text('Guest Wi-Fi paused'), findsOneWidget);
  });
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
  testWidgets(
    'Templates search both channels and show draft plus published state',
    (t) async {
      final r = _Messages();
      await _show(t, r, const MessageTemplatesPage());
      expect(find.text('Published · v2'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'welcome');
      await t.pump();
      expect(find.text('Welcome email'), findsOneWidget);
      expect(find.text('Pass receipt'), findsNothing);
      await t.enterText(find.byType(TextField), 'none');
      await t.pump();
      expect(find.text('No matching templates'), findsOneWidget);
      await t.tap(find.byTooltip('Clear search'));
      await t.pump();
      expect(find.text('Pass receipt'), findsOneWidget);
    },
  );

  testWidgets(
    'Create email, insert a field, retry without duplicates, and cancel publication',
    (t) async {
      final r = _Messages()
        ..empty = true
        ..failOnce = true;
      await _show(t, r, const MessageTemplatesPage());
      await tap(t, 'New template');
      await tap(t, 'Email');
      await t.enterText(find.byType(TextField).first, 'Receipt');
      await t.enterText(find.byType(TextField).last, 'Welcome ');
      await t.pump();
      await tap(t, 'Save draft');
      expect(r.creationKeys, isEmpty);
      await t.enterText(find.byType(TextField).at(1), 'Hello');
      await t.pump();
      await tap(t, 'Insert detail');
      await tap(t, 'Guest name');
      await tap(t, 'Save draft');
      expect(r.creationKeys, hasLength(1));
      await tap(t, 'Save draft');
      expect(r.creationKeys, hasLength(2));
      expect(r.creationKeys.toSet(), hasLength(1));
      expect(r.samples, {'guest_name': 'Amina'});
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('Welcome Amina'), findsOneWidget);
      await tap(t, 'Publish');
      await tap(t, 'Cancel');
      expect(r.keys, isEmpty);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Edit message'), findsOneWidget);
      await tap(t, 'Save draft');
      expect(r.edits, isEmpty);
      expect(r.creationKeys, hasLength(2));
    },
  );

  testWidgets(
    'Preview failure keeps a saved draft and retry reads it without writing again',
    (t) async {
      final r = _Messages()..previewFails = true;
      await _show(t, r, const MessageTemplatesPage());
      await tap(t, 'Pass receipt');
      await t.enterText(find.byType(TextField), 'Hello {{guest_name}}');
      await t.pump();
      await tap(t, 'Save draft');
      expect(
        r.edits.single['expected_draft_version_id'],
        'fixture-template-version-003',
      );
      expect(r.edits.single['expected_published_version_number'], 2);
      expect(find.text('Draft saved. Preview unavailable.'), findsOneWidget);
      expect(find.text('Publish'), findsNothing);
      r.previewFails = false;
      await tap(t, 'Preview');
      expect(r.edits, hasLength(1));
      expect(find.text('Hello Amina'), findsOneWidget);
      r.wrongVersion = true;
      await tap(t, 'Publish');
      await tap(t, 'Publish');
      expect(find.text('Published'), findsNothing);
      expect(find.text('Version history'), findsNothing);
      r.wrongVersion = false;
      await tap(t, 'Publish');
      await tap(t, 'Publish');
      expect(r.keys.toSet(), hasLength(1));
      expect(find.text('Published'), findsOneWidget);
    },
  );

  testWidgets('New SMS from an empty list and unsaved exit protection', (
    t,
  ) async {
    final r = _Messages()..empty = true;
    await _show(t, r, const MessageTemplatesPage());
    await tap(t, 'New template');
    await t.enterText(find.byType(TextField).first, 'Pass');
    await t.enterText(find.byType(TextField).last, 'Hi');
    await t.pump();
    await tap(t, 'Cancel');
    expect(find.text('Discard changes?'), findsOneWidget);
    await tap(t, 'Cancel');
    expect(find.text('Hi'), findsOneWidget);
    await tap(t, 'Save draft');
    expect(r.input?['channel'], 'SMS');
    expect(r.input?['subject'], isNull);
    expect(find.text('No message has been sent.'), findsOneWidget);
    expect(r.keys, isEmpty);
  });

  testWidgets('Stale edits keep the text and cannot overwrite a newer draft', (
    t,
  ) async {
    final r = _Messages()..conflict = true;
    await _show(t, r, const MessageTemplatesPage());
    await tap(t, 'Welcome email');
    await t.enterText(find.byType(TextField).last, 'Unsent text');
    await t.pump();
    await tap(t, 'Save draft');
    expect(r.edits.single['expected_draft_version_id'], isNull);
    expect(r.edits.single['expected_published_version_number'], 1);
    expect(find.text('Unsent text'), findsOneWidget);
    expect(find.text('Publish'), findsNothing);
    expect(find.text('Save draft'), findsNothing);
    await tap(t, 'Message templates');
    await tap(t, 'Discard');
    expect(find.text('New template'), findsOneWidget);
  });

  testWidgets(
    'History is read-only, expandable and rejects unrelated records',
    (t) async {
      final r = _Messages();
      await _show(t, r, const MessageTemplatesPage());
      await tap(t, 'Pass receipt');
      await tap(t, 'Version history');
      await tap(t, 'Version 3');
      expect(find.textContaining('Thanks for choosing'), findsOneWidget);
      await tap(t, 'Version 3');
      expect(find.textContaining('Thanks for choosing'), findsNothing);
      r.wrongVersion = true;
      await t.tap(find.byTooltip('Refresh'));
      await t.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Version 3'), findsNothing);
      expect(find.text('Publish'), findsNothing);
    },
  );

  testWidgets('Template list waits for data and respects access denial', (
    t,
  ) async {
    final r = _Messages()
      ..wait = Completer<void>()
      ..problem = 'permissionDenied';
    await _show(t, r, const MessageTemplatesPage());
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    r.wait!.complete();
    await t.pumpAndSettle();
    expect(find.text('Access restricted'), findsOneWidget);
    expect(find.text('New template'), findsNothing);
  });

  testWidgets(
    'Read-only published preview matches the selected version and creates no draft',
    (t) async {
      final r = _Messages()..wrongVersion = true;
      await _show(t, r, const MessageTemplatesPage());
      await tap(t, 'Welcome email');
      await tap(t, 'Preview');
      expect(find.text('Message preview'), findsNothing);
      r.wrongVersion = false;
      await tap(t, 'Preview');
      expect(find.text('Message preview'), findsOneWidget);
      expect(find.text('Publish'), findsNothing);
      await tap(t, 'Back to editor');
      expect(find.text('Edit message'), findsOneWidget);
      expect(r.edits, isEmpty);
      expect(r.keys, isEmpty);
    },
  );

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
  testWidgets('Search and review an invitation without activating it', (
    t,
  ) async {
    final r = _Settings()..invited = true;
    await _show(t, r, const RolesPermissionsPage());
    await t.enterText(find.byType(TextField), 'unknown');
    await t.pump();
    expect(find.text('No matching members'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'STAFF');
    await t.pump();
    expect(find.text('first@example.test'), findsNothing);
    await tap(t, 'staff@example.test');
    await tap(t, 'Network operator');
    await tap(t, 'Review changes');
    await tap(t, 'Save changes');
    expect(r.reviewed, unorderedEquals(['SALES_AGENT', 'NETWORK_OPERATOR']));
    expect(r.reviewedStatus, 'INVITED');
    expect(find.text('Roles updated'), findsOneWidget);
    expect(find.textContaining('Access starts'), findsOneWidget);
    expect(find.text('Review changes'), findsNothing);
  });
  testWidgets(
    'A conflicting role review reloads the team before another edit',
    (t) async {
      final r = _Settings()..conflict = true;
      await _show(t, r, const RolesPermissionsPage());
      await tap(t, 'staff@example.test');
      await tap(t, 'Network operator');
      await tap(t, 'Review changes');
      await tap(t, 'Save changes');
      expect(r.reviewedStatus, 'ACTIVE');
      expect(find.textContaining('Access changed.'), findsOneWidget);
      expect(find.text('Roles updated'), findsNothing);
      expect(find.text('Review changes'), findsNothing);
      await tap(t, 'View team');
      expect(r.reads, 2);
    },
  );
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

class _Messages extends _Settings {
  final creationKeys = <String>[];
  final edits = <Row>[];
  bool failOnce = false, previewFails = false, wrongVersion = false;
  Row? input;
  Map<String, String>? samples;

  @override
  Future<List<Row>> fetchTemplates() async {
    await wait?.future;
    if (problem != null) throw OwnerRepositoryException(problem!);
    if (empty) return [];
    return [
      ...await super.fetchTemplates(),
      {
        'template_id': 'mail',
        'channel': 'EMAIL',
        'name': 'Welcome email',
        'subject': 'Welcome',
        'body': 'Hello',
        'published_version_number': 1,
      },
    ];
  }

  @override
  Future<Row> createTemplate({
    required String idempotencyKey,
    required Row body,
  }) async {
    creationKeys.add(idempotencyKey);
    if (failOnce) {
      failOnce = false;
      throw const OwnerRepositoryException('offline');
    }
    input = body;
    return {
      ...body,
      'template_id': 'created',
      'draft_version_id': 'new',
      'allowed_variables': ['guest_name'],
    };
  }

  @override
  Future<Row> updateTemplate({
    required String templateId,
    required Row body,
  }) async {
    edits.add(body);
    if (conflict) {
      throw const OwnerRepositoryException(
        'conflict',
        apiCode: 'TEMPLATE_DRAFT_CONFLICT',
      );
    }
    input = body;
    return {
      ...body,
      'template_id': templateId,
      'draft_version_id': 'new',
      'allowed_variables': ['guest_name'],
      'published_version_number': 2,
    };
  }

  @override
  Future<Row> previewTemplate({
    required String templateId,
    required Map<String, String> variables,
  }) async {
    if (previewFails) throw const OwnerRepositoryException('offline');
    if (templateId == 'mail' && input == null) {
      return {
        'template_id': templateId,
        'version_id': 'mail-live',
        'status': 'PUBLISHED',
        'version_number': wrongVersion ? 2 : 1,
        'rendered_subject': 'Welcome',
        'rendered_body': 'Hello',
        'sent': false,
      };
    }
    samples = variables;
    return {
      'version_id': 'new',
      'sent': false,
      'rendered_subject': input?['subject'],
      'rendered_body': (input!['body'] as String).replaceAll(
        '{{guest_name}}',
        variables['guest_name'] ?? '',
      ),
    };
  }

  @override
  Future<Row> publishTemplate({
    required String templateId,
    required String draftVersionId,
    required String idempotencyKey,
  }) async => {
    ...await super.publishTemplate(
      templateId: templateId,
      draftVersionId: draftVersionId,
      idempotencyKey: idempotencyKey,
    ),
    if (wrongVersion) 'version_id': 'different',
  };

  @override
  Future<List<Row>> fetchTemplateVersions(String templateId) async => [
    for (final row in await super.fetchTemplateVersions(templateId))
      {...row, 'template_id': wrongVersion ? 'another' : templateId},
  ];
}
