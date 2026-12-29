import 'dart:convert';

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

  test('site detail refuses inventory from a different site', () async {
    FlutterSecureStorage.setMockInitialValues({
      'washaspot_owner_access_token': 'test-only',
    });
    for (final mismatch in ['site', 'routers', 'access_points']) {
      final api = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            expect(request.url.path, '/api/v1/owner/sites/here');
            return http.Response(
              jsonEncode({
                'site': {'site_id': mismatch == 'site' ? 'elsewhere' : 'here'},
                if (mismatch != 'site')
                  mismatch: [
                    {'site_id': 'elsewhere'},
                  ],
              }),
              200,
            );
          }),
        ),
      );
      await expectLater(
        api.fetchSite('here'),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (e) => e.messageKey,
            'reason',
            'invalidApiResponse',
          ),
        ),
      );
    }
  });
  test('editing a location patches only that location and validates the saved fields', () async {
    FlutterSecureStorage.setMockInitialValues({
      'washaspot_owner_access_token': 'test-only',
    });
    var mode = 0;
    final api = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          expect(request.method, 'PATCH');
          expect(request.url.path, '/api/v1/owner/sites/site-1');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body, {
            'name': 'Sinza',
            'guest_wifi_name': 'Guest',
            'time_zone': 'Africa/Dar_es_Salaam',
          });
          return http.Response(
            jsonEncode({
              ...body,
              'site_id': mode == 1 ? 'site-2' : 'site-1',
              if (mode == 2) 'guest_wifi_name': 'Old',
            }),
            200,
          );
        }),
      ),
    );
    Future<void> save() => api.updateSite(
      siteId: 'site-1',
      name: 'Sinza',
      timeZone: 'Africa/Dar_es_Salaam',
      guestWifiName: 'Guest',
    );
    await save();
    for (mode = 1; mode <= 2; mode++) {
      await expectLater(
        save(),
        throwsA(
          isA<OwnerRepositoryException>().having(
            (e) => e.messageKey,
            'reason',
            'invalidApiResponse',
          ),
        ),
      );
    }
  });
}
