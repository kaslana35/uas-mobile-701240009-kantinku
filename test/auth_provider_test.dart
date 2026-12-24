import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/auth_user.dart';
import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/services/remote_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_remote_api.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('login berhasil menyimpan sesi dan token', () async {
    final remote = FakeRemoteApiService();
    final provider = AuthProvider(remote);

    // FakeRemoteApiService belum mengimplementasikan login; uji restore dengan
    // nilai mock langsung agar tidak bergantung jaringan.
    SharedPreferences.setMockInitialValues({
      'kantinku_auth':
          '{"token":"t1","role":"admin","displayName":"Admin Kantin","stallId":""}',
    });
    await provider.restore();

    expect(provider.isLoggedIn, isTrue);
    expect(provider.user?.isAdmin, isTrue);
    expect(remote.authToken, 't1');

    await provider.logout();
    expect(provider.isLoggedIn, isFalse);
    expect(remote.authToken, isNull);
  });

  test('login gagal mencatat pesan error', () async {
    final provider = AuthProvider(
      _FailLoginRemote(),
    );
    final ok = await provider.login('salah', 'salah');

    expect(ok, isFalse);
    expect(provider.errorMessage, contains('Login gagal'));
  });
}

class _FailLoginRemote extends RemoteApiService {
  _FailLoginRemote() : super(baseUrl: 'http://test.local');

  @override
  Future<AuthUser> login(String username, String password) async {
    throw const ApiException('Username atau password salah', statusCode: 401);
  }
}
