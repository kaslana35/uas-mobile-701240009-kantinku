import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../models/dining_table.dart';
import '../models/menu_item.dart';
import '../models/order_summary.dart';
import '../models/stall.dart';

/// Kegagalan jaringan atau HTTP 4xx/5xx. Tidak pernah ditelan diam-diam.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException(${statusCode ?? 'network'}): $message';
}

/// Backend utama online (json-server).
///
/// Kandidat base URL dicoba berurutan:
/// 1. `KANTINKU_API_BASE_URLS` — beberapa alamat dipisah koma (USB + Wi-Fi)
/// 2. `KANTINKU_API_BASE_URL`  — satu alamat (kompatibilitas lama)
/// 3. Default: 127.0.0.1 → localhost → 10.0.2.2
class RemoteApiService {
  static const Duration requestTimeout = Duration(seconds: 8);
  static const Duration fallbackTimeout = Duration(seconds: 3);

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  final List<String> _candidates;
  String? _activeBaseUrl;

  RemoteApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _ownsClient = client == null,
        baseUrl = baseUrl ?? configuredBaseUrls.first,
        _candidates = baseUrl != null ? <String>[baseUrl] : configuredBaseUrls;

  /// Pisah string "a,b,c" jadi daftar URL, buang spasi & entri kosong.
  static List<String> parseUrls(String raw) => raw
      .split(',')
      .map((url) => url.trim())
      .where((url) => url.isNotEmpty)
      .toList();

  static List<String> get configuredBaseUrls {
    final multi =
        parseUrls(const String.fromEnvironment('KANTINKU_API_BASE_URLS'));
    if (multi.isNotEmpty) return multi;

    final single = const String.fromEnvironment('KANTINKU_API_BASE_URL');
    if (single.isNotEmpty) return <String>[single];

    return const <String>[
      'http://127.0.0.1:3001',
      'http://localhost:3001',
      'http://10.0.2.2:3001',
    ];
  }

  static String get defaultBaseUrl => configuredBaseUrls.first;

  /// Alamat yang terakhir berhasil dipakai (untuk diagnosa).
  String? get activeBaseUrl => _activeBaseUrl;

  Uri _uri(String base, String path) => Uri.parse('$base$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  void dispose() {
    if (_ownsClient) _client.close();
  }

  /// Mencoba tiap kandidat. Kegagalan jaringan → lanjut ke alamat berikutnya.
  /// HTTP 4xx/5xx dianggap jawaban sah dari server → langsung dilempar.
  Future<http.Response> _send(
    Future<http.Response> Function(String base) request,
  ) async {
    final timeout = _candidates.length > 1 ? fallbackTimeout : requestTimeout;
    Object? lastError;

    for (final base in _candidates) {
      try {
        final response = await request(base).timeout(timeout);
        if (response.statusCode == 200 || response.statusCode == 201) {
          _activeBaseUrl = base;
          return response;
        }
        developer.log(
          'HTTP ${response.statusCode} dari $base: ${response.body}',
          name: 'RemoteApiService',
          level: 900,
        );
        throw ApiException(
          'Server merespons HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        );
      } on ApiException catch (error, stack) {
        if (error.statusCode != null) rethrow;
        developer.log(
          '$base gagal: $error',
          name: 'RemoteApiService',
          error: error,
          stackTrace: stack,
          level: 900,
        );
        lastError = error;
      } on TimeoutException catch (error, stack) {
        developer.log(
          'Timeout $base setelah ${timeout.inSeconds}s: $error',
          name: 'RemoteApiService',
          error: error,
          stackTrace: stack,
          level: 900,
        );
        lastError = const ApiException('Koneksi ke REST API timeout');
      } on http.ClientException catch (error, stack) {
        developer.log(
          'Gagal terhubung ke $base: $error',
          name: 'RemoteApiService',
          error: error,
          stackTrace: stack,
          level: 900,
        );
        lastError = ApiException('Gagal terhubung ke REST API: ${error.message}');
      }
    }

    if (lastError is ApiException) throw lastError;
    throw const ApiException('Tidak ada endpoint REST API yang bisa dijangkau');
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
    final response = await _send((base) => _client.get(_uri(base, '/menus')));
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
    final body = jsonEncode(menu.toJson());
    final response = await _send(
      (base) => _client.post(
        _uri(base, '/menus'),
        headers: _headers,
        body: body,
      ),
    );
    final decoded = _decode(response.body);
    if (decoded is! Map) {
      throw const ApiException('Format POST /menus harus berupa objek');
    }
    return MenuItem.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<MenuItem> updateMenu(MenuItem menu) async {
    final body = jsonEncode(menu.toJson());
    final response = await _send(
      (base) => _client.put(
        _uri(base, '/menus/${Uri.encodeComponent(menu.id)}'),
        headers: _headers,
        body: body,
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
      (base) => _client.delete(_uri(base, '/menus/${Uri.encodeComponent(id)}')),
    );
  }

  Future<List<DiningTable>> fetchTables() async {
    final response = await _send((base) => _client.get(_uri(base, '/tables')));
    final decoded = _decode(response.body);
    if (decoded is! List) {
      throw const ApiException('Format GET /tables harus berupa array');
    }
    return decoded.map((entry) {
      if (entry is! Map) {
        throw const ApiException('Setiap meja harus berupa objek JSON');
      }
      return DiningTable.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
  }

  Future<void> occupyTable(String id) async {
    final body = jsonEncode({'isOccupied': 1});
    await _send(
      (base) => _client.put(
        _uri(base, '/tables/${Uri.encodeComponent(id)}'),
        headers: _headers,
        body: body,
      ),
    );
  }

  Future<List<OrderSummary>> fetchOrders() async {
    final response = await _send((base) => _client.get(_uri(base, '/orders')));
    final decoded = _decode(response.body);
    if (decoded is! List) {
      throw const ApiException('Format GET /orders harus berupa array');
    }
    return decoded.map((entry) {
      if (entry is! Map) {
        throw const ApiException('Setiap pesanan harus berupa objek JSON');
      }
      return OrderSummary.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
  }

  /// Idempoten: kalau `clientOrderId` sudah pernah terkirim, tidak POST lagi.
  Future<void> sendOrder(OrderSummary order) async {
    final body = jsonEncode(order.toJson());
    await _send((base) async {
      final existing = await _client.get(_uri(
        base,
        '/orders?clientOrderId=${Uri.encodeComponent(order.clientOrderId)}',
      ));
      if (existing.statusCode == 200) {
        final decoded = _decode(existing.body);
        if (decoded is List && decoded.isNotEmpty) return existing;
      }
      return _client.post(
        _uri(base, '/orders'),
        headers: _headers,
        body: body,
      );
    });
  }

  // --- Lapak ---

  Future<List<Stall>> fetchStalls() async {
    final response = await _send((base) => _client.get(_uri(base, '/stalls')));
    final decoded = _decode(response.body);
    if (decoded is! List) {
      throw const ApiException('Format GET /stalls harus berupa array');
    }
    return decoded.map((entry) {
      if (entry is! Map) {
        throw const ApiException('Setiap lapak harus berupa objek JSON');
      }
      return Stall.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
  }

  Future<Stall> createStall(Stall stall) async {
    final body = jsonEncode(stall.toJson());
    final response = await _send(
      (base) => _client.post(
        _uri(base, '/stalls'),
        headers: _headers,
        body: body,
      ),
    );
    final decoded = _decode(response.body);
    if (decoded is! Map) {
      throw const ApiException('Format POST /stalls harus berupa objek');
    }
    return Stall.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<Stall> updateStall(Stall stall) async {
    final body = jsonEncode(stall.toJson());
    final response = await _send(
      (base) => _client.put(
        _uri(base, '/stalls/${Uri.encodeComponent(stall.id)}'),
        headers: _headers,
        body: body,
      ),
    );
    final decoded = _decode(response.body);
    if (decoded is! Map) {
      throw const ApiException('Format PUT /stalls/:id harus berupa objek');
    }
    return Stall.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> deleteStall(String id) async {
    await _send(
      (base) => _client.delete(_uri(base, '/stalls/${Uri.encodeComponent(id)}')),
    );
  }
}
