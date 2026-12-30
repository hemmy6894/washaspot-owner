import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('owner invoices load all pages and reject repeated invoice records',()async{
    FlutterSecureStorage.setMockInitialValues({'washaspot_owner_access_token':'test-only'});
    final pages=<int>[];
    var repeat=false;
    final repo=ApiOwnerRepository(OwnerApiClient(baseUrl:'https://api.test',client:MockClient((request) async{
      expect(request.method,'GET');
      expect(request.url.path,'/api/v1/owner/subscription/invoices');
      final page=int.parse(request.url.queryParameters['page']!);
      pages.add(page);
      return http.Response(jsonEncode({'data':[{'invoice_id':repeat?'id-1':'id-$page','amount':15000,'status':'CONFIRMED','currency':'TZS'}],
        'meta':{'current_page':page,'last_page':2,'total':2}}),200);
    })));
    expect((await repo.fetchInvoices()).map((item)=>item.invoiceId),['id-1','id-2']);
    expect(pages,[1,2]);
    repeat=true;
    await expectLater(repo.fetchInvoices(),throwsA(isA<OwnerRepositoryException>()));
  });

  test('router and usage counters are returned on a session', () async {
    FlutterSecureStorage.setMockInitialValues({
      'washaspot_owner_access_token': 'test',
    });
    final api = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient(
          (r) async => http.Response(
            jsonEncode({
              'session_id': 's1',
              'site_id': 'l1',
              'router_id': 'r1',
              'bytes_in': 829,
              'bytes_out': 5000000000,
              'status': 'ACTIVE',
            }),
            200,
          ),
        ),
      ),
    );
    final session = await api.fetchSessionDetail('s1');
    expect(session.routerId, 'r1');
    expect(session.bytesOut, 5000000000);
    expect(session.bytesIn, 829);
  });

  test(
    'lost batch reply retries one key, then opens the persisted batch',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'washaspot_owner_access_token': 'test',
      });
      final keys = <String>[];
      final api = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((r) async {
            if (r.method == 'POST') {
              keys.add(r.headers['Idempotency-Key']!);
              expect(jsonDecode(r.body)['quantity'], 20);
              if (keys.length == 1) return http.Response('{}', 503);
            }
            return http.Response(
              jsonEncode({
                'batch_id': 'b1',
                'site_id': 's1',
                'plan_id': 'p1',
                'requested_quantity': 20,
                'status': 'READY',
                'voucher_count': 20,
              }),
              200,
            );
          }),
        ),
      );
      const plan = OwnerWifiPlan(
        planId: 'p1',
        siteId: 's1',
        name: 'Pass',
        priceAmount: 1000,
        currency: 'TZS',
        durationSeconds: 3600,
        enabled: true,
        voucherIssuanceEnabled: true,
      );
      await expectLater(
        api.issueBatch(plan, 20),
        throwsA(isA<OwnerRepositoryException>()),
      );
      expect((await api.issueBatch(plan, 20)).batchId, 'b1');
      expect((await api.issueBatch(plan, 20)).isReady, isTrue);
      expect(keys, hasLength(2));
      expect(keys.first, keys.last);
    },
  );

  for (final pairing in [true, false]) {
    for (final mode in ['BUILT_IN', 'BOTH']) {
      test('guest Wi-Fi mode $mode pairing=$pairing rejects a downgrade', () async {
        FlutterSecureStorage.setMockInitialValues({
          'washaspot_owner_access_token': 'owner-test',
        });
        var omitOptions = false;
        final api = ApiOwnerRepository(
          OwnerApiClient(
            baseUrl: 'https://api.test',
            client: MockClient((r) async {
              expect(r.url.path, endsWith(pairing ? '/onboarding' : '/guest-setup'));
              final options = {'wifi_mode': mode, 'wifi_ssid': 'NJ PUBLIC INTERNET'};
              expect(jsonDecode(r.body), {
                if (pairing) 'guest_setup': true else 'confirmed': true,
                ...options,
              });
              return http.Response(jsonEncode({
                'status': 'PENDING',
                'router_id': 'r1',
                'command': 'private',
                if (!omitOptions) ...options,
              }), pairing ? 201 : 200);
            }),
          ),
        );
        Future<RouterOnboarding> request() => api.prepareGuestSetup(
          'r1', pairing: pairing, wifiMode: mode, wifiSsid: 'NJ PUBLIC INTERNET',
        );
        final receipt = await request();
        expect(receipt.wifiMode, mode);
        expect(receipt.wifiSsid, 'NJ PUBLIC INTERNET');
        expect(receipt.guestVerified, isFalse);
        omitOptions = true;
        await expectLater(request(), throwsA(isA<OwnerRepositoryException>()));
      });
    }
  }

  test('guest setup is explicit and bundle updates retain location', () async {
    FlutterSecureStorage.setMockInitialValues({
      'washaspot_owner_access_token': 'owner-test',
    });
    final api = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((r) async {
          if (r.url.path.endsWith('/guest-setup')) {
            expect(jsonDecode(r.body), {'confirmed': true});
            return http.Response(
              jsonEncode({
                'status': 'PENDING',
                'command': 'script',
                'test_code': 'TEST',
              }),
              200,
            );
          }
          expect(r.url.path, '/api/v1/owner/plans/p1');
          expect(r.method, 'PATCH');
          expect(jsonDecode(r.body), {'enabled': false});
          return http.Response(
            jsonEncode({
              'plan_id': 'p1',
              'site_id': 's1',
              'name': 'Day',
              'price_amount': 500,
              'currency': 'TZS',
              'duration_seconds': 3600,
              'enabled': false,
            }),
            200,
          );
        }),
      ),
    );
    expect(
      (await api.prepareGuestSetup('r1', pairing: false)).testCode,
      'TEST',
    );
    expect((await api.editPlan('p1', {'enabled': false})).siteId, 's1');
  });

  test(
    'invitation acceptance sends a single-use token without a bearer token',
    () async {
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({
                'member_id': 'member-001',
                'status': 'ACTIVE',
                'mfa_required': true,
              }),
              200,
            );
          }),
        ),
      );
      final token = 'a' * 64;
      await repository.acceptInvitation(
        token: token,
        newPassword: 'a-long-new-password',
      );
      await repository.acceptInvitation(token: 'b' * 64);
      expect(requests, hasLength(2));
      expect(requests.first.url.path, '/api/v1/owner/invitations/accept');
      expect(requests.first.headers.containsKey('authorization'), isFalse);
      expect(jsonDecode(requests.first.body), {
        'token': token,
        'password': 'a-long-new-password',
        'password_confirmation': 'a-long-new-password',
      });
      expect(jsonDecode(requests.last.body), {'token': 'b' * 64});
    },
  );

  test('router verification keeps configuration, transport, and identity errors distinct', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    for (final entry in {
      'ROUTER_INTEGRATION_DISABLED': 'routerIntegrationUnavailable',
      'ROUTER_GATEWAY_UNAVAILABLE': 'routerGatewayUnavailable',
      'ROUTER_GATEWAY_INVALID_RESPONSE': 'routerIdentityMismatch',
    }.entries) {
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'error': {'code': entry.key, 'message': 'Unavailable'},
              }),
              503,
            ),
          ),
        ),
      );
      await expectLater(
        repository.requestVerification(
          routerId: 'router-1',
          kind: 'private-reachability',
          idempotencyKey: 'verification-test-1',
        ),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (error) => error.messageKey,
            'messageKey',
            entry.value,
          ),
        ),
      );
    }
  });

  test(
    'router connection reads and saves settings for the selected router',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({
                'router_id': request.url.pathSegments[4],
                'management_ip': '10.77.0.3',
                'username': 'monitor',
                'peer_status': request.method == 'PATCH'
                    ? 'MANUAL_CLAIMED'
                    : 'NOT_STARTED',
                'wireguard_server_public_key':
                    'TU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU1NTU0=',
                'configured': request.method == 'PATCH',
              }),
              200,
            );
          }),
        ),
      );

      final before = await repository.fetchRouterConnection('router-two');
      expect(before.configured, isFalse);
      final saved = await repository.configureRouterConnection(
        routerId: 'router-two',
        managementIp: '10.77.0.3',
        username: 'monitor',
        password: 'private-test-password',
        serialNumber: 'TEST-ROUTER-02',
        wireguardPublicKey: 'Tk5OTk5OTk5OTk5OTk5OTk5OTk5OTk5OTk5OTk5OTk4=',
      );
      expect(saved.configured, isTrue);
      expect(saved.peerStatus, 'MANUAL_CLAIMED');
      expect(saved.serverPublicKey, isNotNull);
      expect(requests.map((request) => request.method), ['GET', 'PATCH']);
      expect(
        requests.every(
          (request) =>
              request.url.path == '/api/v1/owner/routers/router-two/connection',
        ),
        isTrue,
      );
      expect(jsonDecode(requests.last.body), {
        'management_ip': '10.77.0.3',
        'username': 'monitor',
        'password': 'private-test-password',
        'serial_number': 'TEST-ROUTER-02',
        'wireguard_public_key': 'Tk5OTk5OTk5OTk5OTk5OTk5OTk5OTk5OTk5OTk5OTk4=',
      });
      expect(requests.first.body, isEmpty);
      expect(
        requests.last.headers['authorization'],
        'Bearer owner-token-test-only',
      );
    },
  );

  test(
    'router onboarding starts once and reads status for the selected router',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({
                'router_id': 'router-two',
                'status': request.method == 'POST'
                    ? 'PENDING'
                    : 'PEER_INSTALLED',
                'management_ip': '10.77.0.3',
                'connection_configured': request.method == 'GET',
                if (request.method == 'POST') 'command': '/tool fetch ...',
              }),
              request.method == 'POST' ? 201 : 200,
            );
          }),
        ),
      );

      final started = await repository.startRouterOnboarding('router-two');
      expect(started.status, 'PENDING');
      expect(started.command, '/tool fetch ...');
      final after = await repository.fetchRouterOnboarding('router-two');
      expect(after.status, 'PEER_INSTALLED');
      expect(after.connectionConfigured, isTrue);
      expect(after.command, isNull);
      expect(requests.map((request) => request.method), ['POST', 'GET']);
      expect(
        requests.every(
          (request) =>
              request.url.path == '/api/v1/owner/routers/router-two/onboarding',
        ),
        isTrue,
      );
      expect(requests.first.body, isEmpty);
    },
  );

  test(
    'password recovery uses generic request and one-time completion routes',
    () async {
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            if (request.url.path == '/api/v1/owner/auth/recovery-requests') {
              return http.Response('{"accepted":true}', 202);
            }
            if (request.url.path ==
                '/api/v1/owner/auth/recoveries/RecoveryToken123/complete') {
              return http.Response('', 204);
            }
            return http.Response('', 404);
          }),
        ),
      );

      await repository.requestPasswordRecovery(email: 'owner@example.test');
      await repository.completePasswordRecovery(
        token: 'RecoveryToken123',
        newPassword: 'new-password-123',
        confirmation: 'new-password-123',
      );

      expect(requests.map((request) => request.method), ['POST', 'POST']);
      expect(requests.first.url.path, '/api/v1/owner/auth/recovery-requests');
      expect(jsonDecode(requests.first.body), {'email': 'owner@example.test'});
      expect(
        requests.last.url.path,
        '/api/v1/owner/auth/recoveries/RecoveryToken123/complete',
      );
      expect(jsonDecode(requests.last.body), {
        'new_password': 'new-password-123',
        'new_password_confirmation': 'new-password-123',
      });
      expect(
        requests.every(
          (request) => !request.headers.containsKey('authorization'),
        ),
        true,
      );
    },
  );

  test('branding logo upload sends a private multipart image and returns its asset ID', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    http.Request? captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'asset_id': 'asset-001',
          'content_type': 'image/png',
          'size_bytes': 4,
          'status': 'STORED',
        }),
        201,
      );
    });
    final repository = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    final asset = await repository.uploadBrandingAsset(
      siteId: 'site-001',
      filename: 'logo.png',
      bytes: Uint8List.fromList([1, 2, 3, 4]),
    );
    expect(asset['asset_id'], 'asset-001');
    expect(captured?.url.path, '/api/v1/owner/sites/site-001/branding/assets');
    expect(captured?.headers['authorization'], 'Bearer owner-token-test-only');
    expect(
      captured?.headers['content-type'],
      startsWith('multipart/form-data;'),
    );
    expect(captured?.body, contains('name="file"'));
    expect(captured?.body, contains('logo.png'));
  });

  test(
    'direct login confirms the selected owner and clears a rejected token',
    () async {
      var rejected = false;
      final api = OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/owner/auth/sign-in') {
            expect(jsonDecode(request.body)['owner_id'], 'second');
            expect(request.headers.containsKey('authorization'), isFalse);
            return http.Response(
              jsonEncode({
                'access_token': 'session-test',
                'token_type': 'Bearer',
              }),
              200,
            );
          }
          expect(request.url.path, '/api/v1/owner/me');
          expect(request.headers['authorization'], 'Bearer session-test');
          if (rejected) return http.Response('{}', 401);
          return http.Response(
            jsonEncode({
              'owner_id': 'second',
              'business_name': 'Second shop',
              'email': 'owner@example.test',
            }),
            200,
          );
        }),
      );
      final repo = ApiOwnerRepository(api);
      Future<SignInResult> login() => repo.startSignIn(
        email: 'owner@example.test',
        password: 'provided-by-test',
        ownerId: 'second',
      );
      expect(((await login()) as SignedIn).profile.ownerId, 'second');
      expect(await api.readAccessToken(), 'session-test');
      rejected = true;
      await expectLater(login(), throwsA(isA<OwnerRepositoryException>()));
      expect(await api.readAccessToken(), isNull);
    },
  );

  test('ambiguous login responses never create a session', () async {
    final api = OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'challenge_id': 'pending',
            'access_token': 'unexpected',
            'token_type': 'Bearer',
          }),
          202,
        ),
      ),
    );
    await expectLater(
      ApiOwnerRepository(
        api,
      ).startSignIn(email: 'owner@example.test', password: 'provided-by-test'),
      throwsA(isA<OwnerRepositoryException>()),
    );
    expect(await api.readAccessToken(), isNull);
  });

  test(
    'MFA verifies, loads current owner, reads Dashboard, and signs out',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final response = switch (request.url.path) {
          '/api/v1/owner/auth/sign-in' => http.Response(
            jsonEncode({
              'challenge_id': 'challenge-001',
              'delivery_method': 'EMAIL',
              'masked_destination': 'o***@example.test',
              'expires_at': '2026-12-21T12:05:00Z',
              'resend_after_seconds': 30,
            }),
            202,
          ),
          '/api/v1/owner/auth/mfa/email/verify' => http.Response(
            jsonEncode({
              'access_token': 'owner-token-test-only',
              'token_type': 'Bearer',
              'expires_at': '2026-12-21T20:00:00Z',
              'owner': {
                'owner_id': 'owner-001',
                'membership_id': 'membership-001',
                'business_name': 'Example Guest Wi-Fi',
                'email': 'owner@example.test',
                'roles': ['ACCOUNT_OWNER'],
              },
            }),
            200,
          ),
          '/api/v1/owner/me' => http.Response(
            jsonEncode({
              'owner_id': 'owner-001',
              'membership_id': 'membership-001',
              'business_name': 'Example Guest Wi-Fi',
              'email': 'owner@example.test',
              'roles': ['ACCOUNT_OWNER'],
            }),
            200,
          ),
          '/api/v1/owner/dashboard' => http.Response(
            jsonEncode({
              'owner': {
                'owner_id': 'owner-001',
                'membership_id': 'membership-001',
                'business_name': 'Example Guest Wi-Fi',
                'email': 'owner@example.test',
                'roles': ['ACCOUNT_OWNER'],
              },
              'subscription': {
                'status': 'ACTIVE',
                'price_amount': 15000,
                'currency': 'TZS',
                'billing_interval': 'MONTHLY',
                'valid_until': '2027-01-21T00:00:00Z',
              },
              'site_count': 2,
              'router_summary': {
                'online': 3,
                'total': 4,
                'stale': 1,
                'as_of': '2026-12-21T12:00:00Z',
              },
              'data_freshness': 'CURRENT',
              'setup_progress': {
                'status': 'IN_PROGRESS',
                'next_step': 'CONNECT_AND_VERIFY_ROUTER',
                'steps': [],
              },
            }),
            200,
          ),
          '/api/v1/owner/dashboard/session-preview' => http.Response(
            jsonEncode({
              'data': [],
              'meta': {
                'current_page': 1,
                'per_page': 1,
                'total': 0,
                'last_page': 1,
              },
            }),
            200,
          ),
          '/api/v1/owner/auth/sign-out' => http.Response('', 204),
          _ => http.Response('', 404),
        };
        return response;
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final result = await repository.startSignIn(
        email: 'owner@example.test',
        password: 'provided-by-test',
      );
      final challenge = result as SignInChallenge;
      expect(challenge.challengeId, 'challenge-001');
      expect(challenge.resendAfterSeconds, 30);
      expect(requests.first.url.path, '/api/v1/owner/auth/sign-in');
      expect(requests.first.headers.containsKey('authorization'), isFalse);

      final owner = await repository.verifyEmailCode(
        challenge: challenge,
        code: '123456',
      );
      expect(owner.ownerId, 'owner-001');
      expect(owner.businessName, 'Example Guest Wi-Fi');
      expect(requests[2].url.path, '/api/v1/owner/me');
      expect(
        requests[2].headers['authorization'],
        'Bearer owner-token-test-only',
      );

      final dashboard = await repository.fetchDashboard(owner);
      expect(dashboard.routersOnline, 3);
      expect(dashboard.routersTotal, 4);
      expect(dashboard.connectedSessions, 0);
      expect(dashboard.setupComplete, isFalse);
      expect(dashboard.wifiSalesTzs, isNull);

      await repository.signOut();
      expect(requests.last.url.path, '/api/v1/owner/auth/sign-out');
      expect(
        requests.last.headers['authorization'],
        'Bearer owner-token-test-only',
      );
      expect(await repository.restoreSession(), isNull);
    },
  );

  test(
    'renewal sends one idempotent request and polls backend status',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/subscription/renewal-preview')) {
          return http.Response(
            jsonEncode({
              'invoice_id': 'invoice-001',
              'amount': 15000,
              'currency': 'TZS',
              'invoice_status': 'PENDING',
              'entitlement_status': 'EXPIRED',
              'provider': 'PALMPESA',
              'payment_method': 'MOBILE_MONEY',
              'phone': null,
              'pending_renewal_id': 'renewal-001',
            }),
            200,
          );
        }
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'renewal_id': 'renewal-001',
              'invoice_id': 'invoice-001',
              'provider': 'PALMPESA',
              'payment_method': 'MOBILE_MONEY',
              'payment_status': 'PENDING',
              'entitlement_status': 'EXPIRED',
              'provider_order_id': 'order-001',
              'created_at': '2026-12-21T12:00:00Z',
              'provider_status': 'PENDING',
              'failure_reason': null,
              'amount': 15000,
              'currency': 'TZS',
            }),
            202,
          );
        }
        return http.Response(
          jsonEncode({
            'renewal_id': 'renewal-001',
            'invoice_id': 'invoice-001',
            'provider': 'PALMPESA',
            'payment_method': 'MOBILE_MONEY',
            'payment_status': 'CONFIRMED',
            'entitlement_status': 'ACTIVE',
            'provider_order_id': 'order-001',
            'created_at': '2026-12-21T12:00:00Z',
            'provider_status': 'COMPLETED',
            'failure_reason': null,
            'amount': 15000,
            'currency': 'TZS',
            'valid_until': '2027-02-12T00:00:00Z',
          }),
          200,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final preview = await repository.fetchRenewalPreview();
      expect(preview.pendingRenewalId, 'renewal-001');
      final pending = await repository.requestRenewal(
        invoiceId: 'invoice-001',
        phone: '+255712345678',
        idempotencyKey: 'renewal-idempotency-test',
      );
      expect(pending.paymentStatus, 'PENDING');
      expect(requests.last.url.path, '/api/v1/owner/subscription/renewals');
      expect(
        requests.last.headers['idempotency-key'],
        'renewal-idempotency-test',
      );
      expect(jsonDecode(requests.last.body), {
        'invoice_id': 'invoice-001',
        'phone': '+255712345678',
        'payment_method': 'MOBILE_MONEY',
      });

      final confirmed = await repository.fetchRenewalStatus('renewal-001');
      expect(confirmed.paymentStatus, 'CONFIRMED');
      expect(confirmed.entitlementStatus, 'ACTIVE');
      expect(confirmed.validUntil, DateTime.utc(2027, 2, 12));
      expect(
        requests.last.url.path,
        '/api/v1/owner/subscription/renewals/renewal-001',
      );
    },
  );

  test(
    'router preview, action request, and status use server responses',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET' &&
            request.url.path.endsWith('/routers/router-001/actions')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'request_id': 'request-001',
                  'action_id': 'action-001',
                  'router_id': 'router-001',
                  'action': 'REBOOT',
                  'status': 'CONFIRMED',
                  'requested_at': '2026-12-21T12:00:00Z',
                  'confirmed_at': '2026-12-21T12:01:00Z',
                  'error_code': null,
                  'safe_summary': 'Router action status returned by backend.',
                },
              ],
              'meta': {
                'current_page': 1,
                'per_page': 100,
                'total': 1,
                'last_page': 1,
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/impact-preview')) {
          return http.Response(
            jsonEncode({
              'preview_id': 'preview-001',
              'action': 'REBOOT',
              'affected_active_sessions': 12,
              'management_access_preserved': true,
              'requires_on_site_recovery': false,
              'warnings': [],
              'impact_count_verified': false,
              'expires_at': '2026-12-21T12:05:00Z',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'request_id': 'request-001',
            'action_id': 'action-001',
            'router_id': 'router-001',
            'action': 'REBOOT',
            'status': request.method == 'POST' ? 'REQUESTED' : 'CONFIRMED',
            'requested_at': '2026-12-21T12:00:00Z',
            'confirmed_at': '2026-12-21T12:01:00Z',
            'error_code': null,
            'safe_summary': 'Router action status returned by backend.',
          }),
          request.method == 'POST' ? 202 : 200,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final preview = await repository.fetchRouterActionImpact(
        routerId: 'router-001',
        action: 'REBOOT',
      );
      expect(preview.previewId, 'preview-001');
      expect(preview.affectedActiveSessions, 12);
      expect(preview.impactCountVerified, isFalse);
      final requested = await repository.requestRouterAction(
        routerId: 'router-001',
        action: 'REBOOT',
        impactPreviewId: preview.previewId,
        idempotencyKey: 'router-action-test-key',
      );
      expect(requested.status, 'REQUESTED');
      expect(requests[1].headers['idempotency-key'], 'router-action-test-key');
      expect(jsonDecode(requests[1].body), {
        'action': 'REBOOT',
        'impact_preview_id': 'preview-001',
        'confirmed': true,
      });
      final status = await repository.fetchRouterActionStatus(
        routerId: 'router-001',
        requestId: 'request-001',
      );
      expect(status.status, 'CONFIRMED');
      expect(
        requests.last.url.path,
        '/api/v1/owner/routers/router-001/actions/request-001',
      );
      final history = await repository.fetchRouterActionHistory(
        routerId: 'router-001',
      );
      expect(history.single.requestId, 'request-001');
      expect(history.single.requestedAt, '2026-12-21T12:00:00Z');
      expect(
        requests.last.url.path,
        '/api/v1/owner/routers/router-001/actions',
      );
      expect(requests.last.url.queryParameters, {
        'page': '1',
        'per_page': '100',
      });
    },
  );

  test(
    'locations are owner-scoped reads and site creation is idempotent',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'site_id': 'site-001',
                  'name': 'Mikocheni',
                  'time_zone': 'Africa/Dar_es_Salaam',
                  'status': 'ACTIVE',
                  'created_at': '2026-12-21T12:00:00Z',
                },
              ],
              'meta': {
                'current_page': 1,
                'per_page': 100,
                'total': 1,
                'last_page': 1,
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'site_id': 'site-002',
            'name': 'Sinza',
            'guest_wifi_name': 'Venue Wi-Fi',
            'address': 'Example address',
            'time_zone': 'Africa/Dar_es_Salaam',
            'status': 'ACTIVE',
            'created_at': '2026-12-21T12:00:00Z',
          }),
          201,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final sites = await repository.fetchSites();
      expect(sites.single.name, 'Mikocheni');
      expect(sites.single.routerCount, isNull);
      expect(sites.single.accessPointCount, isNull);
      expect(sites.single.activeSessionCount, isNull);
      expect(requests.single.url.path, '/api/v1/owner/sites');
      expect(
        requests.single.headers['authorization'],
        'Bearer owner-token-test-only',
      );
      final created = await repository.createSite(
        name: 'Sinza',
        timeZone: 'Africa/Dar_es_Salaam',
        guestWifiName: 'Venue Wi-Fi',
        address: 'Example address',
        idempotencyKey: 'site-create-test-key',
      );
      expect(created.siteId, 'site-002');
      expect(created.guestWifiName, 'Venue Wi-Fi');
      expect(requests.last.headers['idempotency-key'], 'site-create-test-key');
      expect(jsonDecode(requests.last.body), {
        'name': 'Sinza',
        'time_zone': 'Africa/Dar_es_Salaam',
        'guest_wifi_name': 'Venue Wi-Fi',
        'address': 'Example address',
      });
    },
  );

  test(
    'site create detects a server that silently drops Guest Wi-Fi name',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      var posts = 0;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            posts++;
            return http.Response(
              jsonEncode({
                'site_id': 'site-legacy',
                'name': 'Mikocheni',
                'time_zone': 'Africa/Dar_es_Salaam',
                'status': 'ACTIVE',
              }),
              201,
            );
          }),
        ),
      );
      await expectLater(
        repository.createSite(
          name: 'Mikocheni',
          timeZone: 'Africa/Dar_es_Salaam',
          guestWifiName: 'Venue Wi-Fi',
          idempotencyKey: 'site-legacy-test-key',
        ),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (error) => error.messageKey,
            'messageKey',
            'siteGuestWifiNotSaved',
          ),
        ),
      );
      expect(posts, 1);
    },
  );

  test(
    'locations load all pages and keep unavailable AP counts unknown',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requestedPages = <String?>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            final page = request.url.queryParameters['page'];
            requestedPages.add(page);
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'site_id': 'site-$page',
                    'name': page == '1' ? 'Mikocheni' : 'Sinza',
                    'status': 'ACTIVE',
                    'time_zone': 'Africa/Dar_es_Salaam',
                    'router_count': page == '1' ? 2 : 1,
                    'online_router_count': 1,
                    'access_point_count': null,
                    'active_session_count': page == '1' ? 32 : 14,
                  },
                ],
                'meta': {
                  'current_page': int.parse(page!),
                  'per_page': 100,
                  'total': 2,
                  'last_page': 2,
                },
              }),
              200,
            );
          }),
        ),
      );

      final sites = await repository.fetchSites();
      expect(requestedPages, ['1', '2']);
      expect(sites.map((site) => site.name), ['Mikocheni', 'Sinza']);
      expect(sites.first.routerCount, 2);
      expect(sites.first.onlineRouterCount, 1);
      expect(sites.first.activeSessionCount, 32);
      expect(sites.first.accessPointCount, isNull);
    },
  );

  test('blocked uptime endpoint returns telemetry unavailable, not sample measurements', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    http.Request? captured;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'NETWORK_TELEMETRY_UNAVAILABLE',
                'message': 'Unavailable',
              },
            }),
            503,
          );
        }),
      ),
    );
    await expectLater(
      repository.fetchSiteUptime(
        siteId: 'site-001',
        from: DateTime.utc(2026, 12, 1),
        to: DateTime.utc(2026, 12, 8),
      ),
      throwsA(
        isA<OwnerRepositoryException>().having(
          (error) => error.messageKey,
          'messageKey',
          'telemetryUnavailable',
        ),
      ),
    );
    expect(captured?.url.path, '/api/v1/owner/sites/site-001/uptime');
    expect(captured?.url.queryParameters['from'], startsWith('2026-12-01'));
  });

  test(
    'AP registration uses one idempotency key and reads the saved AP',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      var creates = 0;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            expect(
              request.headers['authorization'],
              'Bearer owner-token-test-only',
            );
            if (request.method == 'POST') {
              creates++;
              expect(request.url.path, '/api/v1/owner/sites/site-001/aps');
              expect(request.headers['idempotency-key'], 'ap-registration-001');
              expect(jsonDecode(request.body), {
                'name': 'Lobby access point',
                'device_type': 'MIKROTIK_ROUTEROS',
              });
            } else {
              expect(
                request.url.path,
                '/api/v1/owner/sites/site-001/aps/ap-001',
              );
            }
            return http.Response(
              jsonEncode({
                'ap_id': 'ap-001',
                'site_id': 'site-001',
                'name': 'Lobby access point',
                'device_type': 'MIKROTIK_ROUTEROS',
                'status': 'UNKNOWN',
                'compatibility': 'UNKNOWN',
                'last_seen_at': null,
              }),
              request.method == 'POST' ? 201 : 200,
            );
          }),
        ),
      );
      final saved = await repository.registerAccessPoint(
        siteId: 'site-001',
        name: ' Lobby access point ',
        deviceType: 'MIKROTIK_ROUTEROS',
        idempotencyKey: 'ap-registration-001',
      );
      expect(saved.apId, 'ap-001');
      expect(saved.status, 'UNKNOWN');
      expect(saved.lastSeenAt, isNull);
      final fetched = await repository.fetchAccessPoint(
        siteId: 'site-001',
        apId: saved.apId,
      );
      expect(fetched.apId, saved.apId);
      expect(creates, 1);
    },
  );

  test(
    'AP inventory reads every owner-scoped page and preserves unknown status',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final pages = <String>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            expect(request.url.path, '/api/v1/owner/sites/site-001/aps');
            expect(
              request.headers['authorization'],
              'Bearer owner-token-test-only',
            );
            final page = request.url.queryParameters['page']!;
            pages.add(page);
            return http.Response(
              jsonEncode({
                'data': page == '1'
                    ? [
                        {
                          'ap_id': 'ap-lobby',
                          'name': 'Lobby access point',
                          'compatibility': 'SUPPORTED',
                          'status': 'ONLINE',
                          'last_seen_at': '2026-12-20T09:55:00Z',
                        },
                      ]
                    : [
                        {
                          'ap_id': 'ap-office',
                          'name': 'Office access point',
                          'compatibility': 'UNSUPPORTED',
                          'status': 'UNKNOWN',
                          'last_seen_at': null,
                        },
                      ],
                'meta': {'last_page': 2},
              }),
              200,
            );
          }),
        ),
      );
      final accessPoints = await repository.fetchSiteAccessPoints('site-001');
      expect(pages, ['1', '2']);
      expect(accessPoints.map((point) => point.name), [
        'Lobby access point',
        'Office access point',
      ]);
      expect(accessPoints.first.lastSeenAt, DateTime.utc(2026, 12, 20, 9, 55));
      expect(accessPoints.last.status, 'UNKNOWN');
      expect(accessPoints.last.lastSeenAt, isNull);
    },
  );

  test(
    'site detail reads owner-scoped router records and equipment counts',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      http.Request? captured;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode({
                'site': {
                  'site_id': 'site-001',
                  'name': 'Mikocheni',
                  'status': 'ACTIVE',
                  'time_zone': 'Africa/Dar_es_Salaam',
                },
                'router_count': 2,
                'online_router_count': 1,
                'ap_count': null,
                'routers': [
                  {
                    'router_id': 'router-001',
                    'site_id': 'site-001',
                    'display_name': 'Router 01H',
                    'model': 'RB750Gr3',
                    'private_reachability': 'UNKNOWN',
                    'guest_readiness': 'NOT_VERIFIED',
                    'last_seen_at': null,
                  },
                ],
              }),
              200,
            );
          }),
        ),
      );
      final site = await repository.fetchSite('site-001');
      expect(site.routerCount, 2);
      expect(site.onlineRouterCount, 1);
      expect(site.accessPointCount, isNull);
      expect(site.name, 'Mikocheni');
      expect(site.routers?.single.routerId, 'router-001');
      expect(site.routers?.single.displayName, 'Router 01H');
      expect(site.routers?.single.model, 'RB750Gr3');
      expect(site.routers?.single.guestReadiness, 'NOT_VERIFIED');
      expect(site.routers?.single.lastSeenAt, isNull);
      expect(captured?.url.path, '/api/v1/owner/sites/site-001');
    },
  );

  test(
    'duplicate router registration opens the existing owner router',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            if (request.method == 'POST') {
              return http.Response(
                jsonEncode({
                  'error': {
                    'code': 'ROUTER_SERIAL_CONFLICT',
                    'message': 'Already registered.',
                    'details': {
                      'router_id': 'router-001',
                      'site_id': 'site-001',
                    },
                  },
                }),
                409,
              );
            }
            return http.Response(
              jsonEncode({
                'router_id': 'router-001',
                'site_id': 'site-001',
                'display_name': 'Router 01H',
                'private_reachability': 'UNKNOWN',
                'guest_readiness': 'NOT_VERIFIED',
              }),
              200,
            );
          }),
        ),
      );
      final router = await repository.registerRouter(
        siteId: 'site-001',
        displayName: 'Router 01H',
        model: 'RB750Gr3',
        serialNumber: 'HM30B2499SJ',
        idempotencyKey: 'register-existing-001',
      );
      expect(router.alreadyRegistered, isTrue);
      expect(router.routerId, 'router-001');
      expect(requests.map((request) => request.method), ['POST', 'GET']);
    },
  );

  test(
    'active customer view reads anonymous sessions from dashboard preview',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      http.Request? captured;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'session_id': 'session-001',
                    'site_id': 'site-001',
                    'started_at': '2026-12-21T09:00:00Z',
                    'expires_at': '2026-12-21T21:00:00Z',
                    'remaining_seconds': 3600,
                    'status': 'ACTIVE',
                    'payment_method': 'VOUCHER',
                    'provider': null,
                  },
                ],
                'meta': {
                  'current_page': 1,
                  'per_page': 100,
                  'total': 1,
                  'last_page': 1,
                },
              }),
              200,
            );
          }),
        ),
      );
      final sessions = await repository.fetchSessionPreview();
      expect(sessions.single.sessionId, 'session-001');
      expect(sessions.single.paymentMethod, 'VOUCHER');
      expect(sessions.single.remainingSeconds, 3600);
      expect(captured?.url.path, '/api/v1/owner/dashboard/session-preview');
      expect(captured?.url.queryParameters['per_page'], '100');
    },
  );

  test('router detail is read by its backend ID and status fields', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    http.Request? captured;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'router_id': 'router-001',
              'site_id': 'site-001',
              'display_name': 'Router 01',
              'private_reachability': 'UNREACHABLE',
              'guest_readiness': 'NOT_VERIFIED',
              'last_seen_at': null,
            }),
            200,
          );
        }),
      ),
    );
    final router = await repository.fetchRouter('router-001');
    expect(router.displayName, 'Router 01');
    expect(router.status, 'UNREACHABLE');
    expect(router.guestReadiness, 'NOT_VERIFIED');
    expect(captured?.url.path, '/api/v1/owner/routers/router-001');
  });

  test(
    'router registration is saved but disabled verification is not success',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST' && request.url.path.endsWith('/routers')) {
          return http.Response(
            jsonEncode({
              'router_id': 'router-001',
              'site_id': 'site-001',
              'display_name': 'Router 01',
              'model': 'hAP ax2',
              'status': 'UNVERIFIED',
              'created_at': '2026-12-21T12:00:00Z',
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'ROUTER_INTEGRATION_DISABLED',
              'message': 'Verification unavailable.',
            },
          }),
          503,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final router = await repository.registerRouter(
        siteId: 'site-001',
        displayName: 'Router 01',
        model: 'hAP ax2',
        idempotencyKey: 'router-register-test-key',
      );
      expect(router.status, 'UNVERIFIED');
      expect(requests.first.url.path, '/api/v1/owner/sites/site-001/routers');
      expect(
        requests.first.headers['idempotency-key'],
        'router-register-test-key',
      );
      await expectLater(
        repository.requestPrivateReachability(
          routerId: router.routerId,
          idempotencyKey: 'router-verify-test-key',
        ),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (error) => error.messageKey,
            'messageKey',
            'routerIntegrationUnavailable',
          ),
        ),
      );
      expect(
        requests.last.url.path,
        '/api/v1/owner/routers/router-001/verifications/private-reachability',
      );
    },
  );

  test('router setup requests three distinct backend checks', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
        jsonEncode({
          'verification_id': 'verification-${paths.length}',
          'router_id': 'router-001',
          'kind': 'GUEST_SIGN_IN',
          'status': 'PASSED',
          'requested_at': '2026-12-21T12:00:00Z',
          'completed_at': '2026-12-21T12:00:01Z',
        }),
        201,
      );
    });
    final repository = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    for (final kind in const [
      'private-reachability',
      'guest-sign-in',
      'accounting',
    ]) {
      final check = await repository.requestVerification(
        routerId: 'router-001',
        kind: kind,
        idempotencyKey: 'verify-$kind-001',
      );
      expect(check.status, 'PASSED');
    }
    expect(paths, [
      '/api/v1/owner/routers/router-001/verifications/private-reachability',
      '/api/v1/owner/routers/router-001/verifications/guest-sign-in',
      '/api/v1/owner/routers/router-001/verifications/accounting',
    ]);
  });

  test('router setup restores only current connection check results', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    http.Request? captured;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'verification_id': 'new-2',
                  'kind': 'PRIVATE_REACHABILITY',
                  'status': 'FAILED',
                  'safe_summary': 'Current result',
                },
                {
                  'verification_id': 'new-1',
                  'kind': 'PRIVATE_REACHABILITY',
                  'status': 'PASSED',
                  'safe_summary': 'Earlier result',
                },
              ],
              'meta': {'last_page': 1},
            }),
            200,
          );
        }),
      ),
    );

    final checks = await repository.fetchCurrentVerifications('router-001');
    expect(
      captured?.url.path,
      '/api/v1/owner/routers/router-001/verifications',
    );
    expect(captured?.url.queryParameters['current_only'], '1');
    expect(checks, hasLength(1));
    expect(checks.single.kind, 'PRIVATE_REACHABILITY');
    expect(checks.single.status, 'FAILED');
  });

  test(
    'plans read and create use the current duration-seconds contract',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final plan = {
          'plan_id': 'plan-001',
          'site_id': 'site-001',
          'name': '24-hour Wi-Fi',
          'price_amount': 3000,
          'currency': 'TZS',
          'duration_seconds': 86400,
          'enabled': true,
          'bandwidth_profile_id': null,
        };
        if (request.method == 'GET' && request.url.path.endsWith('/plan-001')) {
          return http.Response(jsonEncode(plan), 200);
        }
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'data': [plan],
              'meta': {
                'current_page': 1,
                'per_page': 100,
                'total': 1,
                'last_page': 1,
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode(plan), 201);
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final plans = await repository.fetchPlans();
      expect(plans.single.durationSeconds, 86400);
      final detail = await repository.fetchPlan('plan-001');
      expect(detail.name, '24-hour Wi-Fi');
      expect(requests[1].url.path, '/api/v1/owner/plans/plan-001');
      final created = await repository.createPlan(
        siteId: 'site-001',
        name: '24-hour Wi-Fi',
        priceAmount: 3000,
        durationSeconds: 86400,
        enabled: true,
        idempotencyKey: 'owner-plan-create-test-001',
      );
      expect(created.planId, 'plan-001');
      expect(
        requests.last.headers['Idempotency-Key'],
        'owner-plan-create-test-001',
      );
      expect(jsonDecode(requests.last.body), {
        'site_id': 'site-001',
        'name': '24-hour Wi-Fi',
        'price_amount': 3000,
        'currency': 'TZS',
        'duration_seconds': 86400,
        'enabled': true,
      });
    },
  );

  test(
    'voucher codes are fetched only when the backend marks a batch READY',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      var partial = true;
      var wrongBatch = false;
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/preview')) {
          return http.Response(
            jsonEncode({
              'batch_id': wrongBatch ? 'different' : 'batch-ready',
              'vouchers': [
                {
                  'voucher_id': 'voucher-001',
                  'code': 'ISSUED-ONLY-AFTER-READY',
                  'qr_payload': 'payload-001',
                },
              ],
            }),
            200,
          );
        }
        final ready = request.url.path.endsWith('/batch-ready');
        return http.Response(
          jsonEncode({
            'batch_id': ready ? 'batch-ready' : 'batch-failed',
            'site_id': 'site-001',
            'plan_id': 'plan-001',
            'status': ready ? 'READY' : 'FAILED',
            'voucher_count': ready ? (partial ? 1 : 20) : 0,
            'requested_quantity': 20,
            'created_at': '2026-12-21T12:00:00Z',
            'redeemed_count': ready ? (partial ? 0 : 19) : null,
            'unused_count': ready ? 1 : null,
            'revoked_count': ready ? 0 : null,
            'error_code': ready ? null : 'VOUCHER_PROVISIONER_UNAVAILABLE',
          }),
          200,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      await expectLater(
        repository.fetchIssuedVoucherCodes('batch-failed'),
        throwsA(isA<OwnerRepositoryException>()),
      );
      await expectLater(
        repository.fetchIssuedVoucherCodes('batch-ready'),
        throwsA(isA<OwnerRepositoryException>()),
      );
      expect(
        requests.where((request) => request.url.path.endsWith('/preview')),
        isEmpty,
      );
      partial = false;
      wrongBatch = true;
      await expectLater(
        repository.fetchIssuedVoucherCodes('batch-ready'),
        throwsA(isA<OwnerRepositoryException>()),
      );
      wrongBatch = false;
      final codes = await repository.fetchIssuedVoucherCodes('batch-ready');
      expect(codes.single['code'], 'ISSUED-ONLY-AFTER-READY');
      expect(
        requests.last.url.path,
        '/api/v1/owner/voucher-batches/batch-ready/preview',
      );
    },
  );

  test(
    'PDF export is created once, polled, then downloaded from its ready path',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'export_id': 'export-001',
              'batch_id': 'batch-001',
              'format': 'PDF',
              'status': 'PENDING',
              'download_path': null,
              'created_at': '2026-12-21T12:00:00Z',
              'expires_at': null,
              'error_code': null,
            }),
            202,
          );
        }
        if (request.url.path.endsWith('/download')) {
          return http.Response.bytes(
            '%PDF-1.4 exported-test'.codeUnits,
            200,
            headers: {'content-type': 'application/pdf'},
          );
        }
        return http.Response(
          jsonEncode({
            'export_id': 'export-001',
            'batch_id': 'batch-001',
            'format': 'PDF',
            'status': 'READY',
            'download_path': '/api/v1/owner/voucher-batches/batch-001/exports/export-001/download',
            'created_at': '2026-12-21T12:00:00Z',
            'expires_at': '2026-12-22T12:00:00Z',
            'error_code': null,
          }),
          200,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final export = await repository.createPdfExport(
        batchId: 'batch-001',
        idempotencyKey: 'export-idempotency-test',
      );
      expect(export.status, 'PENDING');
      expect(
        requests.single.headers['idempotency-key'],
        'export-idempotency-test',
      );
      final status = await repository.fetchPdfExportStatus(
        batchId: 'batch-001',
        exportId: 'export-001',
      );
      expect(status.status, 'READY');
      final bytes = await repository.downloadPdfExport(
        batchId: 'batch-001',
        exportId: 'export-001',
      );
      expect(String.fromCharCodes(bytes), '%PDF-1.4 exported-test');
      expect(
        requests.last.url.path,
        '/api/v1/owner/voucher-batches/batch-001/exports/export-001/download',
      );
    },
  );

  test(
    'disabled voucher revocation returns unavailable, never confirmed',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      late http.Request request;
      final client = MockClient((currentRequest) async {
        request = currentRequest;
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'VOUCHER_REVOCATION_TRANSPORT_DISABLED',
              'message': 'Private revocation transport is unavailable.',
            },
          }),
          503,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      await expectLater(
        repository.requestUnusedRevocation(
          batchId: 'batch-001',
          idempotencyKey: 'revocation-idempotency-test',
        ),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (error) => error.messageKey,
            'messageKey',
            'voucherRevocationUnavailable',
          ),
        ),
      );
      expect(request.method, 'POST');
      expect(request.headers['idempotency-key'], 'revocation-idempotency-test');
      expect(jsonDecode(request.body), {'scope': 'UNUSED', 'confirmed': true});
    },
  );

  test('sales filters are scoped and inconsistent responses fail closed', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final repo = ApiOwnerRepository(OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final row = {'sale_id': 'other', 'status': 'CONFIRMED', 'amount': 500, 'currency': 'TZS'};
        if (request.url.path.endsWith('/sales')) {
          expect(request.url.queryParameters['period'], 'today');
          expect(request.url.queryParameters['refunds'], '1');
          return http.Response(jsonEncode({
            'data': [row], 'meta': {'current_page': 1, 'last_page': 1},
          }), 200);
        }
        return http.Response(jsonEncode(row), 200);
      }),
    ));
    await expectLater(repo.fetchGuestSale('expected'), throwsA(isA<OwnerRepositoryException>()));
    await expectLater(repo.fetchGuestSalesPage(page: 1, today: true, refunds: true),
        throwsA(isA<OwnerRepositoryException>()));
  });

  test('guest sales list and detail use API saved statuses', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/v1/owner/sales') {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'sale_id': 'sale-001',
                'site_id': 'site-001',
                'status': 'PENDING',
                'amount': 2000,
                'currency': 'TZS',
                'duration_seconds': 43200,
                'payment_method': 'MOBILE_MONEY',
                'provider': 'PALMPESA',
              },
            ],
            'meta': {
              'current_page': 1,
              'per_page': 100,
              'total': 1,
              'last_page': 1,
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'sale_id': 'sale-001',
          'site_id': 'site-001',
          'status': 'CONFIRMED',
          'amount': 2000,
          'currency': 'TZS',
          'duration_seconds': 43200,
          'payment_method': 'MOBILE_MONEY',
          'provider': 'PALMPESA',
          'refund_status': 'NONE',
          'confirmed_at': '2026-12-21T12:00:00Z',
        }),
        200,
      );
    });
    final repository = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );

    final sales = await repository.fetchGuestSales(status: 'PENDING');
    expect(sales.single.status, 'PENDING');
    expect(requests.first.url.queryParameters['status'], 'PENDING');
    final detail = await repository.fetchGuestSale('sale-001');
    expect(detail.status, 'CONFIRMED');
    expect(detail.refundStatus, 'NONE');
    expect(requests.last.url.path, '/api/v1/owner/sales/sale-001');
  });

  test(
    'today sales total comes from the scoped sales page and does not invent settlement',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      late http.Request request;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((incoming) async {
            request = incoming;
            return http.Response(
              jsonEncode({
                'totals': {'confirmed_amount': 68000, 'pending_amount': 2000},
                'data':[{'sale_id':'p1','site_name':'Sinza','status':'PENDING','amount':2000,'currency':'TZS','created_at':'2026-12-31T22:00:00Z','local_time':'2027-01-01T01:00:00+03:00','business_date':'2027-01-01'}],
              }),
              200,
            );
          }),
        ),
      );
      final summary = await repository.fetchTodaySalesSummary();
      expect(request.url.path, '/api/v1/owner/sales');
      expect(request.url.queryParameters,{'period':'today','per_page':'3'});
      expect(summary.latest.single.siteName,'Sinza');
      expect(summary.latest.single.localTime!.hour,1);
      expect(summary.latest.single.createdAt!.hour,22);
      expect(summary.confirmedAmount, 68000);
      expect(summary.settledAmount, isNull);
    },
  );

  test('guest payment list reads the next owner-scoped API page', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final requests = <http.Request>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          requests.add(request);
          final page = int.parse(request.url.queryParameters['page']!);
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'sale_id': 'sale-$page',
                  'status': 'PENDING',
                  'amount': 2000,
                  'currency': 'TZS',
                  'payment_method': 'MOBILE_MONEY',
                },
              ],
              'meta': {'current_page': page, 'last_page': 2},
            }),
            200,
          );
        }),
      ),
    );
    final first = await repository.fetchGuestSalesPage(
      status: 'PENDING',
      page: 1,
    );
    final second = await repository.fetchGuestSalesPage(
      status: 'PENDING',
      page: 2,
    );
    expect(first.sales.single.saleId, 'sale-1');
    expect(first.hasMore, isTrue);
    expect(second.sales.single.saleId, 'sale-2');
    expect(second.hasMore, isFalse);
    expect(requests.last.url.queryParameters['status'], 'PENDING');
  });

  test('report filters and calendar dates are sent without a preset period', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        expect(request.url.path, '/api/v1/owner/reports/filters');
        return http.Response(jsonEncode({
          'today': '2026-12-30',
          'sites': [
            {'id':'site1','name':'Sinza','routers':[{'id':'router1','name':'NJ 01'}]},
          ],
        }),200);
      }
      expect(request.url.path, '/api/v1/owner/reports/exports');
      expect(jsonDecode(request.body), {
        'report_type':'GUEST_SALES','site_id':'site1','router_id':'router1',
        'from':'2026-12-03','to':'2026-12-12','format':'PDF',
      });
      return http.Response(jsonEncode({'export_id':'export1','format':'PDF','status':'PENDING'}),202);
    });
    final repo = ApiOwnerRepository(OwnerApiClient(baseUrl: 'https://api.test', client: client));
    final options = await repo.fetchReportFilters();
    expect(options.today, DateTime(2026,12,30));
    expect(options.locations.single.routers, {'router1':'NJ 01'});
    await repo.createGuestSalesExport(siteId: 'site1', routerId: 'router1', period: 'custom',
      from: '2026-12-03', to:'2026-12-12', format:'PDF', idempotencyKey:'custom-report');
  });

  test(
    'guest sales export uses idempotent job, status, then ready file',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/download')) {
          return http.Response.bytes(
            'date,amount\n2026-12-01,2000'.codeUnits,
            200,
            headers: {'content-type': 'text/csv'},
          );
        }
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'export_id': 'export-001',
              'status': 'PENDING',
              'format': 'CSV',
              'download_path': null,
            }),
            202,
          );
        }
        return http.Response(
          jsonEncode({
            'export_id': 'export-001',
            'status': 'READY',
            'format': 'CSV',
            'download_path':
                '/api/v1/owner/reports/exports/export-001/download',
          }),
          200,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );

      final pending = await repository.createGuestSalesExport(
        from: '2026-12-01T00:00:00Z',
        to: '2026-12-31T23:59:59Z',
        format: 'CSV',
        idempotencyKey: 'report-idempotency-test',
      );
      expect(pending.status, 'PENDING');
      expect(
        requests.first.headers['idempotency-key'],
        'report-idempotency-test',
      );
      expect(jsonDecode(requests.first.body), {
        'report_type': 'GUEST_SALES',
        'site_id': null,
        'from': '2026-12-01T00:00:00Z',
        'to': '2026-12-31T23:59:59Z',
        'format': 'CSV',
      });
      final ready = await repository.fetchReportExport(pending.exportId);
      expect(ready.status, 'READY');
      expect(
        String.fromCharCodes(await repository.downloadReportExport(ready)),
        contains('amount'),
      );
      expect(
        requests.last.url.path,
        '/api/v1/owner/reports/exports/export-001/download',
      );
    },
  );

  test('resend validates the agent, pending status, expiry and replacement ID', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token', value: 'owner-token-test-only',
    );
    final response = <String,Object?>{
      'agent_id': 'a1', 'status':'INACTIVE', 'name':'Amina',
      'invitation_status':'PENDING_ACCEPTANCE', 'site_ids':['s1'],
      'voucher_batch_ids':[], 'invitation_id':'fresh',
      'invitation_expires_at':'2035-01-01T00:00:00Z',
    };
    final repo = ApiOwnerRepository(OwnerApiClient(
      baseUrl:'https://api.test', client:MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/owner/agents/a1/invitations');
        expect(request.headers['idempotency-key'], 'agent-resend-01');
        expect(jsonDecode(request.body), {'invitation_id':'old'});
        return http.Response(jsonEncode(response), 202);
      }),
    ));
    Future<OwnerAgent> send() => repo.resendAgentInvitation(
      agentId:'a1', invitationId:'old', idempotencyKey:'agent-resend-01',
    );
    expect((await send()).invitationId, 'fresh');
    for (final entry in {
      'agent_id':'other', 'status':'ACTIVE', 'invitation_status':'ACCEPTED',
      'invitation_id':'old', 'invitation_expires_at':'2000-01-01T00:00:00Z',
    }.entries) {
      final old = response[entry.key];
      response[entry.key] = entry.value;
      await expectLater(send(),throwsA(isA<OwnerRepositoryException>()));
      response[entry.key] = old;
    }
  });

  test('agents and assignment options load all pages and reject mismatched detail', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final client = MockClient((request) async {
      final n = int.parse(request.url.queryParameters['page'] ?? '1');
      final row = {
        'agent_id': 'a$n', 'name': 'Agent $n', 'status': 'INACTIVE',
        'site_ids': ['s$n'], 'voucher_batch_ids': ['b$n'],
        'invitation_status': 'EXPIRED', 'can_manage': false,
      };
      final meta = {'current_page': n, 'last_page': 2};
      if (request.url.path.endsWith('assignment-options')) {
        return http.Response(jsonEncode({
          'meta': meta, 'sites': [{'id': 's$n','name': 'Site $n'}],
          'batches': [{'batch_id': 'b$n', 'site_id': 's$n', 'name': 'Day',
          'duration_seconds': 86400, 'status': 'READY'}],
        }), 200);
      }
      return http.Response(jsonEncode(request.url.path.endsWith('/agents')
          ? {'meta': meta, 'data': [row]} : row), 200);
    });
    final repo = ApiOwnerRepository(OwnerApiClient(baseUrl: 'https://api.test',client: client));
    final agents = await repo.fetchAgents();
    expect(agents.map((a) => a.agentId), ['a1','a2']);
    expect(agents.last.invited, isTrue);
    expect(agents.last.canManage, isFalse);
    final options = await repo.fetchAgentOptions();
    expect(options.sites['s2'], 'Site 2');
    expect(options.batches['b2']!.seconds, 86400);
    await expectLater(repo.fetchAgent('other'), throwsA(isA<OwnerRepositoryException>()));
  });

  test('agent list, invitation, site and voucher assignment and suspension use owner API', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final record = {
        'agent_id': 'agent-001',
        'name': 'Samira',
        'email': 'samira@example.test',
        'site_ids': ['site-001'],
        'status': 'ACTIVE',
        'invitation_status': 'PENDING_ACCEPTANCE',
        'voucher_batch_ids': [],
      };
      if (request.method == 'GET' &&
          request.url.path == '/api/v1/owner/agents') {
        return http.Response(
          jsonEncode({
            'data': [record],
            'meta': {
              'current_page': 1,
              'per_page': 100,
              'total': 1,
              'last_page': 1,
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode(record),
        request.method == 'POST' ? 201 : 200,
      );
    });
    final repository = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    expect((await repository.fetchAgents()).single.agentId, 'agent-001');
    final invited = await repository.createAgent(
      name: 'Samira',
      email: 'samira@example.test',
      siteIds: const ['site-001'],
      voucherBatchIds: const [],
      idempotencyKey: 'agent-invite-key',
    );
    expect(invited.invitationStatus, 'PENDING_ACCEPTANCE');
    expect(requests[1].headers['idempotency-key'], 'agent-invite-key');
    expect(jsonDecode(requests[1].body), {
      'name': 'Samira',
      'email': 'samira@example.test',
      'site_ids': ['site-001'],
      'voucher_batch_ids': [],
    });
    final updated = await repository.updateAgentAssignments(
      agentId: 'agent-001',
      siteIds: const ['site-002'],
    );
    expect(updated.siteIds, ['site-001']);
    expect(requests.last.method, 'PATCH');
    await repository.updateAgent(
      agentId: 'agent-001',
      voucherBatchIds: const ['batch-001'],
      status: 'INACTIVE',
    );
    expect(jsonDecode(requests.last.body), {
      'voucher_batch_ids': ['batch-001'],
      'status': 'INACTIVE',
    });
  });

  test('Integration activity requests only the selected service on every page', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/owner/audit-events');
      final query = request.url.queryParameters;
      expect(query['record_type'], 'guest_gateway');
      expect(query['record_id'], 'g1');
      final page = int.parse(query['page']!);
      return http.Response(jsonEncode({
        'data': [
          {'record_type': 'guest_gateway', 'record_id': 'g1', 'event_id': 'e$page'},
          {'record_type': 'guest_gateway', 'record_id': 'g2'},
          {'record_type': 'other', 'record_id': 'g1'},
        ],
        'meta': {'current_page': page, 'last_page': 2},
      }), 200);
    });
    final repo = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    final activity = await repo.fetchIntegrationActivity(
      recordType: 'guest_gateway',
      recordId: 'g1',
    );
    expect(activity.map((e) => e['event_id']), ['e1', 'e2']);
  });

  test('Settings preserves the reviewed access and business date filters across pages', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    var wrongPage = false;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/owner/me') {
        return http.Response(jsonEncode({
          'business_name': 'NJ Internet',
          'email': 'owner@example.test',
          'country_code': 'TZ',
          'timezone': 'Africa/Dar_es_Salaam',
        }), 200);
      }
      if (path == '/api/v1/owner/members/m1') {
        expect(request.method, 'PATCH');
        expect(jsonDecode(request.body), {
          'roles': ['NETWORK_OPERATOR'],
          'expected_roles': ['SALES_AGENT'],
          'expected_status': 'INVITED',
        });
        return http.Response(jsonEncode({
          'member_id': 'm1',
          'roles': ['NETWORK_OPERATOR'],
          'status': 'INVITED',
        }), 200);
      }
      expect(path, '/api/v1/owner/audit-events');
      expect(request.url.queryParameters['period'], 'last_7_days');
      final page = int.parse(request.url.queryParameters['page']!);
      return http.Response(jsonEncode({
        'data': [{'event_id': 'e$page'}],
        'meta': {'current_page': wrongPage ? 9 : page, 'last_page': 2},
      }), 200);
    });
    final repo = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    final profile = await repo.restoreSession();
    expect(profile?.timezone, 'Africa/Dar_es_Salaam');
    expect(profile?.countryCode, 'TZ');
    final pending = await repo.updateMember(
      memberId: 'm1',
      roles: ['NETWORK_OPERATOR'],
      expectedRoles: ['SALES_AGENT'],
      expectedStatus: 'INVITED',
    );
    expect(pending['status'], 'INVITED');
    final events = await repo.fetchAuditEvents(period: 'last_7_days');
    expect(events.map((event) => event['event_id']), ['e1', 'e2']);
    wrongPage = true;
    await expectLater(
      repo.fetchAuditEvents(period: 'last_7_days'),
      throwsA(isA<OwnerRepositoryException>()),
    );
  });

  test('Message drafts send a creation key and both edit preconditions', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    const draft = {'name': 'Receipt', 'channel': 'SMS', 'body': 'Hi'};
    const path = '/api/v1/owner/message-templates';
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, path);
        expect(request.headers['idempotency-key'], 'create-msg-001');
        expect(jsonDecode(request.body), draft);
        return http.Response('{"template_id":"t1","draft_version_id":"d1"}', 201);
      }
      expect(request.method, 'PATCH');
      expect(request.url.path, '$path/t1');
      expect(jsonDecode(request.body), {
        'body': 'New',
        'expected_draft_version_id': 'd1',
        'expected_published_version_number': null,
      });
      return http.Response('{"error":{"code":"TEMPLATE_DRAFT_CONFLICT","message":"Changed"}}', 409);
    });
    final repo = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    final saved = await repo.createTemplate(
      idempotencyKey: 'create-msg-001',
      body: draft,
    );
    await expectLater(repo.updateTemplate(
      templateId: saved['template_id'] as String,
      body: {
        'body': 'New',
        'expected_draft_version_id': saved['draft_version_id'],
        'expected_published_version_number': null,
      },
    ), throwsA(isA<OwnerRepositoryException>().having(
      (e) => e.apiCode, 'code', 'TEMPLATE_DRAFT_CONFLICT',
    )));
  });

  test(
    'owner settings routes read safe data and confirm explicit updates',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final path = request.url.path;
        if (request.method == 'POST' && path == '/api/v1/owner/members') {
          expect(request.headers['idempotency-key'], 'team-invitation-001');
          return http.Response(
            jsonEncode({
              'member_id': 'member-invited',
              'email': 'new@example.test',
              'roles': ['SALES_AGENT'],
              'status': 'INVITED',
            }),
            202,
          );
        }
        if (path.endsWith('/roles') ||
            path.endsWith('/members') ||
            path.endsWith('/audit-events') ||
            path.endsWith('/message-templates') ||
            path.endsWith('/versions') ||
            path.endsWith('/integrations')) {
          final data = path.endsWith('/roles')
              ? [
                  {
                    'code': 'SALES_AGENT',
                    'label': 'Sales/Agent',
                    'permissions': ['sales.read'],
                  },
                ]
              : path.endsWith('/members')
              ? [
                  {
                    'member_id': 'member-001',
                    'email': 'staff@example.test',
                    'roles': ['SALES_AGENT'],
                    'status': 'ACTIVE',
                  },
                ]
              : path.endsWith('/audit-events')
              ? [
                  {
                    'event_id': 'event-001',
                    'action': 'role.updated',
                    'record_type': 'member',
                    'record_id': 'member-001',
                    'occurred_at': '2026-12-21T12:00:00Z',
                    'safe_after': {'role': 'SALES_AGENT'},
                  },
                ]
              : path.endsWith('/message-templates')
              ? [
                  {
                    'template_id': 'template-001',
                    'channel': 'SMS',
                    'name': 'Pass receipt',
                    'body': 'Code {{pass_code}}',
                    'allowed_variables': ['pass_code'],
                    'draft_version_id': 'version-001',
                  },
                ]
              : path.endsWith('/versions')
              ? [
                  {
                    'version_id': 'version-001',
                    'version_number': 1,
                    'status': 'PUBLISHED',
                  },
                ]
              : <Map<String, Object?>>[];
          return http.Response(
            jsonEncode({
              'data': data,
              'meta': {
                'current_page': 1,
                'per_page': 100,
                'total': data.length,
                'last_page': 1,
              },
            }),
            200,
          );
        }
        if (path.endsWith('/integration-status')) {
          return http.Response(
            jsonEncode({
              'provider': 'PALMPESA',
              'configured': false,
              'status': 'NOT_CONFIGURED',
              'credential_present': false,
              'guest_sales_enabled': false,
              'owner_subscriptions_enabled': false,
            }),
            200,
          );
        }
        if (path.endsWith('/guest-portal/preview')) {
          return http.Response(
            jsonEncode({
              'site_id': 'site-001',
              'branding': {'welcome_text_en': 'Mikocheni Wi-Fi'},
              'plans': [],
            }),
            200,
          );
        }
        if (path.endsWith('/preview')) {
          return http.Response(
            jsonEncode({'rendered_body': 'Code TEST-CODE', 'sent': false}),
            200,
          );
        }
        if (path.endsWith('/branding/publish')) {
          return http.Response(
            jsonEncode({'site_id': 'site-001', 'published_version': 3}),
            200,
          );
        }
        if (path.endsWith('/publish')) {
          return http.Response(
            jsonEncode({'version_id': 'version-001', 'version_number': 1}),
            200,
          );
        }
        if (path.endsWith('/branding')) {
          return http.Response(
            jsonEncode({
              'site_id': 'site-001',
              'display_name': 'Mikocheni Wi-Fi',
              'draft_version': 2,
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'member_id': 'member-001',
            'email': 'staff@example.test',
            'roles': ['NETWORK_OPERATOR', 'SALES_AGENT'],
            'status': 'ACTIVE',
            'draft_version': 3,
            'version_id': 'version-001',
          }),
          200,
        );
      });
      final repository = ApiOwnerRepository(
        OwnerApiClient(baseUrl: 'https://api.test', client: client),
      );
      expect((await repository.fetchRoles()).single['code'], 'SALES_AGENT');
      expect((await repository.fetchMembers()).single['status'], 'ACTIVE');
      expect(
        (await repository.updateMember(
          memberId: 'member-001',
          roles: const ['SALES_AGENT'],
          status: 'ACTIVE',
        ))['member_id'],
        'member-001',
      );
      expect(
        (await repository.inviteMember(
          idempotencyKey: 'team-invitation-001',
          email: 'new@example.test',
          roles: const ['SALES_AGENT'],
        ))['status'],
        'INVITED',
      );
      expect(
        (await repository.fetchAuditEvents()).single['action'],
        'role.updated',
      );
      final templates = await repository.fetchTemplates();
      expect(templates.single['template_id'], 'template-001');
      final preview = await repository.previewTemplate(
        templateId: 'template-001',
        variables: const {'pass_code': 'TEST-CODE'},
      );
      expect(preview['sent'], false);
      final published = await repository.publishTemplate(
        templateId: 'template-001',
        draftVersionId: 'version-001',
        idempotencyKey: 'template-publish-key',
      );
      expect(published['version_id'], 'version-001');
      expect(
        (await repository.fetchTemplateVersions('template-001'))
            .single['status'],
        'PUBLISHED',
      );
      expect((await repository.fetchIntegrations()).isEmpty, true);
      expect(
        (await repository.fetchIntegrationStatus())['status'],
        'NOT_CONFIGURED',
      );
      expect(
        (await repository.fetchBranding('site-001'))['site_id'],
        'site-001',
      );
      expect(
        (await repository.updateBranding(
          siteId: 'site-001',
          body: {'display_name': 'Mikocheni Wi-Fi'},
        ))['site_id'],
        'site-001',
      );
      expect(
        (await repository.publishBranding(
          siteId: 'site-001',
          draftVersion: 3,
          idempotencyKey: 'brand-key',
        ))['published_version'],
        3,
      );
      expect(
        (await repository.previewGuestPortal(
          siteId: 'site-001',
          locale: 'en',
          version: 'DRAFT',
        ))['site_id'],
        'site-001',
      );
      expect(requests.first.url.path, '/api/v1/owner/roles');
      expect(
        requests
            .where(
              (request) =>
                  request.method == 'POST' &&
                  request.url.path.endsWith('/publish'),
            )
            .every((request) => request.headers.containsKey('idempotency-key')),
        true,
      );
    },
  );

  test('bandwidth profiles and impact preview use server contract', () async {
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-token-test-only',
    );
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/bandwidth-applications/impact-preview')) {
        return http.Response(
          jsonEncode({
            'preview_id': 'preview-001',
            'plan_id': 'plan-001',
            'bandwidth_profile_id': 'profile-001',
            'eligible_router_ids': ['router-001'],
            'conflicts': [],
            'expires_at': '2026-12-21T12:10:00Z',
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/bandwidth-applications')) {
        return http.Response(
          jsonEncode({
            'data': [],
            'meta': {
              'current_page': 1,
              'per_page': 100,
              'total': 0,
              'last_page': 1,
            },
          }),
          200,
        );
      }
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'profile_id': 'profile-001',
                'name': 'Standard',
                'download_kbps': 10000,
                'upload_kbps': 5000,
                'status': 'ACTIVE',
              },
            ],
            'meta': {
              'current_page': 1,
              'per_page': 100,
              'total': 1,
              'last_page': 1,
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'profile_id': 'profile-001',
          'name': 'Standard',
          'download_kbps': 10000,
          'upload_kbps': 5000,
          'status': 'ACTIVE',
        }),
        201,
      );
    });
    final repository = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    expect(
      (await repository.fetchBandwidthProfiles()).single.downloadKbps,
      10000,
    );
    final profile = await repository.createBandwidthProfile(
      idempotencyKey: 'test-profile-create-001',
      name: 'Standard',
      downloadKbps: 10000,
      uploadKbps: 5000,
    );
    expect(profile.status, 'ACTIVE');
    expect(requests[1].headers['idempotency-key'], 'test-profile-create-001');
    expect(jsonDecode(requests[1].body), {
      'name': 'Standard',
      'download_kbps': 10000,
      'upload_kbps': 5000,
    });
    final preview = await repository.previewBandwidthApplication(
      planId: 'plan-001',
      profileId: profile.profileId,
    );
    expect((preview['eligible_router_ids'] as List).length, 1);
    expect(
      await repository.fetchBandwidthApplicationHistory('plan-001'),
      isEmpty,
    );
  });

  test(
    'bandwidth profiles and application history read every owner page',
    () async {
      await const FlutterSecureStorage().write(
        key: 'washaspot_owner_access_token',
        value: 'owner-token-test-only',
      );
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            final page = int.parse(request.url.queryParameters['page']!);
            final profile = request.url.path.endsWith('/bandwidth-profiles');
            final data = page == 1
                ? List.generate(
                    100,
                    (index) => profile
                        ? {
                            'profile_id': 'profile-$index',
                            'name': 'Profile $index',
                            'download_kbps': 10000,
                            'upload_kbps': 5000,
                            'status': 'ACTIVE',
                          }
                        : {
                            'application_id': 'application-$index',
                            'status': 'UNVERIFIED',
                          },
                  )
                : [
                    profile
                        ? {
                            'profile_id': 'profile-100',
                            'name': 'Profile 100',
                            'download_kbps': 10000,
                            'upload_kbps': 5000,
                            'status': 'ACTIVE',
                          }
                        : {
                            'application_id': 'application-100',
                            'status': 'CONFIRMED',
                          },
                  ];
            return http.Response(
              jsonEncode({
                'data': data,
                'meta': {'current_page': page, 'last_page': 2},
              }),
              200,
            );
          }),
        ),
      );
      expect((await repository.fetchBandwidthProfiles()).length, 101);
      expect(
        (await repository.fetchBandwidthApplicationHistory('plan-001')).length,
        101,
      );
      expect(requests.map((request) => request.url.queryParameters['page']), [
        '1',
        '2',
        '1',
        '2',
      ]);
    },
  );
}
