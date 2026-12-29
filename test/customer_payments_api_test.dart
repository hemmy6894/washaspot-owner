import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'washaspot_owner_access_token': 'fixture',
    }),
  );
  const path = '/api/v1/owner/payment-preferences/guest-sales';
  final preferences = {
    'default_provider': 'PALMPESA',
    'payment_method': 'MOBILE_MONEY',
    'online_payment_enabled': true,
    'voucher_enabled': true,
    'voucher_available': true,
    'gateway': {
      'status': 'READY',
      'can_manage': true,
      'id': 'current',
      'payment_confirmed': false,
      'enabled': true,
    },
  };
  test('secrets use only the owner gateway POST with no redirects or local persistence', () async {
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer fixture');
      if (request.method == 'POST') {
        expect(request.url.path, '$path/gateway');
        expect(request.followRedirects, false);
        expect(jsonDecode(request.body), {
          'action': 'connect',
          'gateway_id': null,
          'current_password': 'password',
          'api_token': 'key',
          'signing_secret': 'secret',
        });
      } else {
        expect(request.url.path, path);
        expect(request.body, isEmpty);
      }
      return http.Response(jsonEncode(preferences), 200);
    });
    final repo = ApiOwnerRepository(
      OwnerApiClient(baseUrl: 'https://api.test', client: client),
    );
    final result = await repo.changeGuestGateway(
      action: GatewayAction.connect,
      gatewayId: null,
      password: 'password',
      token: ' key ',
      signingSecret: 'secret',
    );
    expect(result.paymentConfirmed, false);
    expect((await repo.customerPayments()).id, 'current');
    expect(await const FlutterSecureStorage().readAll(), {
      'washaspot_owner_access_token': 'fixture',
    });
  });
  test('non-HTTPS requests never send a password', () async {
    final repo = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'http://api.test',
        client: MockClient((_) async => fail('unexpected HTTP request')),
      ),
    );
    await expectLater(
      repo.changeGuestGateway(
        action: GatewayAction.disable,
        gatewayId: 'current',
        password: 'pass',
      ),
      throwsA(
        isA<OwnerRepositoryException>().having(
          (e) => e.apiCode,
          'code',
          'GATEWAY_HTTPS_REQUIRED',
        ),
      ),
    );
  });
  test('malformed responses, mismatched states and wrong passwords are not success', () async {
    var calls = 0;
    final repo = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          expect(jsonDecode(request.body), {
            'action': 'disconnect',
            'gateway_id': 'current',
            'current_password': 'pw',
          });
          return switch (++calls) {
            1 => http.Response('{}', 200),
            2 => http.Response(jsonEncode(preferences), 200),
            _ => http.Response(
              '{"error":{"code":"GATEWAY_PASSWORD_INVALID"}}',
              422,
            ),
          };
        }),
      ),
    );
    for (final code in [null, 'GATEWAY_CHANGED', 'GATEWAY_PASSWORD_INVALID']) {
      await expectLater(
        repo.changeGuestGateway(
          action: GatewayAction.disconnect,
          gatewayId: 'current',
          password: 'pw',
        ),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (e) => e.apiCode,
            'code',
            code,
          ),
        ),
      );
    }
  });
}
