import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';
import '../services/remote_api_service.dart';

/// Sesi login untuk Pemilik Lapak dan Admin; Mahasiswa tetap tanpa login.
class AuthProvider extends ChangeNotifier {
  static const String _storageKey = 'kantinku_auth';

  final RemoteApiService _remote;
  AuthUser? _user;
  String? _errorMessage;
  bool _isLoading = false;

  AuthProvider(this._remote);

  AuthUser? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final restored = AuthUser.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
        _user = restored;
        _remote.authToken = restored.token;
      } on Object catch (error, stack) {
        developer.log('Gagal memulihkan sesi: $error',
            name: 'AuthProvider', error: error, stackTrace: stack);
        await prefs.remove(_storageKey);
      }
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loggedIn = await _remote.login(username.trim(), password);
      _user = loggedIn;
      _remote.authToken = loggedIn.token;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(loggedIn.toJson()));
      return true;
    } on ApiException catch (error, stack) {
      developer.log('Login gagal: $error',
          name: 'AuthProvider', error: error, stackTrace: stack, level: 900);
      _errorMessage = 'Login gagal: ${error.message}';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _user = null;
    _remote.authToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    notifyListeners();
  }
}
