import 'model_codec.dart';

/// Sesi pengguna yang login (Admin Kantin atau Pemilik Lapak).
class AuthUser {
  static const String roleAdmin = 'admin';
  static const String rolePemilikLapak = 'pemilik_lapak';

  final String token;
  final String role;
  final String displayName;
  final String stallId;

  const AuthUser({
    required this.token,
    required this.role,
    required this.displayName,
    this.stallId = '',
  });

  bool get isAdmin => role == roleAdmin;
  bool get isPemilikLapak => role == rolePemilikLapak;
  bool get canManageMenu => isAdmin || isPemilikLapak;
  bool get canManageStalls => isAdmin;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      token: ModelCodec.string(json['token'], 'token'),
      role: ModelCodec.string(json['role'], 'role'),
      displayName: ModelCodec.string(json['displayName'], 'displayName'),
      stallId: ModelCodec.nullableString(json['stallId']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'token': token,
        'role': role,
        'displayName': displayName,
        'stallId': stallId,
      };
}
