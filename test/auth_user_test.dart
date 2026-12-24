import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/auth_user.dart';

void main() {
  test('fromJson ↔ toJson dan turunan peran', () {
    final json = {
      'token': 'tok-1',
      'role': 'pemilik_lapak',
      'displayName': 'Bu Sari',
      'stallId': 'S-001',
    };
    final user = AuthUser.fromJson(json);

    expect(user.toJson(), equals(json));
    expect(user.isPemilikLapak, isTrue);
    expect(user.isAdmin, isFalse);
    expect(user.canManageMenu, isTrue);
    expect(user.canManageStalls, isFalse);
  });

  test('admin dapat mengelola lapak', () {
    const admin = AuthUser(
      token: 'tok-2',
      role: AuthUser.roleAdmin,
      displayName: 'Admin',
    );
    expect(admin.canManageStalls, isTrue);
    expect(admin.canManageMenu, isTrue);
  });
}
