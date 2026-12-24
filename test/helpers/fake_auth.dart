import 'package:kantinku/models/auth_user.dart';
import 'package:kantinku/providers/auth_provider.dart';

import 'fake_remote_api.dart';

const adminUser = AuthUser(
  token: 'admin-token',
  role: AuthUser.roleAdmin,
  displayName: 'Admin Kantin',
);

const ownerUser = AuthUser(
  token: 'owner-token',
  role: AuthUser.rolePemilikLapak,
  displayName: 'Bu Sari',
  stallId: 'S-001',
);

class FakeAuthProvider extends AuthProvider {
  final AuthUser? fakeUser;

  FakeAuthProvider(this.fakeUser) : super(FakeRemoteApiService());

  @override
  AuthUser? get user => fakeUser;

  @override
  bool get isLoggedIn => fakeUser != null;
}
