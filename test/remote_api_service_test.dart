import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kantinku/services/remote_api_service.dart';

/// Hanya `localhost` yang merespons; alamat lain dianggap offline.
MockClient fakeClient() => MockClient((request) async {
      if (!request.url.toString().contains('localhost')) {
        throw http.ClientException('offline', request.url);
      }
      return http.Response('[]', 200, request: request);
    });

void main() {
  group('RemoteApiService fallback', () {
    test('memakai localhost saat alamat LAN gagal', () async {
      final service = RemoteApiService(client: fakeClient());

      final menus = await service.fetchMenus();

      expect(menus, isEmpty);
      expect(service.activeBaseUrl, 'http://localhost:3001');
    });

    test('baseUrl eksplisit tidak fallback ke alamat lain', () async {
      final service = RemoteApiService(
        client: fakeClient(),
        baseUrl: 'http://10.0.2.2:3001',
      );

      await expectLater(
        service.fetchMenus(),
        throwsA(isA<ApiException>()),
      );
      expect(service.activeBaseUrl, isNull);
    });
  });
}
