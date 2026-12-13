import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../models/menu_item.dart';
import '../models/order_summary.dart';

/// Kegagalan jaringan atau HTTP 4xx/5xx. Tidak pernah ditelan diam-diam.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() =>
      'ApiException(${statusCode ?? 'network'}): $message';
}

/// Backend utama online (json-server). Semua request punya timeout 8 detik.
class RemoteApiService {
  static const Duration requestTimeout = Duration(seconds: 8);

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;

  RemoteApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _ownsClient = client == null,
        baseUrl = baseUrl ?? defaultBaseUrl;

  static String get defaultBaseUrl => const String.fromEnvironment(
        'KANTINKU_API_BASE_URL',
        defaultValue: 'http://10.0.2.2:3001',
      );

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  void dispose() {
    if (_ownsClient) _client.close();
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(requestTimeout);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return response;
      }
      developer.log(
        'HTTP ${response.statusCode}: ${response.body}',
        name: 'RemoteApiService',
        level: 900,
      );
      throw ApiException(
        'Server merespons HTTP ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException catch (error, stack) {
      developer.log(
        'Timeout setelah ${requestTimeout.inSeconds}s: $error',
        name: 'RemoteApiService',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      throw const ApiException('Koneksi ke REST API timeout');
    } on http.ClientException catch (error, stack) {
      developer.log(
        'Gagal terhubung: $error',
        name: 'RemoteApiService',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      throw ApiException('Gagal terhubung ke REST API: ${error.message}');
    }
  }

  Object _decode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException catch (error, stack) {
      developer.log(
        'Respons bukan JSON valid: $error',
        name: 'RemoteApiService',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      throw const ApiException('Respons REST API bukan JSON valid');
    }
  }

  Future<List<MenuItem>> fetchMenus() async {
    final response = await _send(() => _client.get(_uri('/menus')));
    final decoded = _decode(response.body);
    if (decoded is! List) {
      throw const ApiException('Format GET /menus harus berupa array');
    }
    return decoded.map((entry) {
      if (entry is! Map) {
        throw const ApiException('Setiap menu harus berupa objek JSON');
      }
      return MenuItem.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
  }

  Future<MenuItem> createMenu(MenuItem menu) async {
    final response = await _send(
      () => _client.post(
        _uri('/menus'),
        headers: _headers,
        body: jsonEncode(menu.toJson()),
      ),
    );
    final decoded = _decode(response.body);
    if (decoded is! Map) {
      throw const ApiException('Format POST /menus harus berupa objek');
    }
    return MenuItem.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<MenuItem> updateMenu(MenuItem menu) async {
    final response = await _send(
      () => _client.put(
        _uri('/menus/${Uri.encodeComponent(menu.id)}'),
        headers: _headers,
        body: jsonEncode(menu.toJson()),
      ),
    );
    final decoded = _decode(response.body);
    if (decoded is! Map) {
      throw const ApiException('Format PUT /menus/:id harus berupa objek');
    }
    return MenuItem.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> deleteMenu(String id) async {
    await _send(
      () => _client.delete(_uri('/menus/${Uri.encodeComponent(id)}')),
    );
  }

  Future<void> sendOrder(OrderSummary order) async {
    await _send(
      () => _client.post(
        _uri('/orders'),
        headers: _headers,
        body: jsonEncode(order.toJson()),
      ),
    );
  }
}
