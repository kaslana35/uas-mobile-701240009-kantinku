import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../models/dining_table.dart';
import '../services/remote_api_service.dart';

/// Daftar meja kantin & status okupansinya (REST-only).
class TableProvider extends ChangeNotifier {
  final RemoteApiService _remote;

  TableProvider(this._remote);

  List<DiningTable> _tables = [];
  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;

  List<DiningTable> get tables => List.unmodifiable(_tables);
  List<DiningTable> get availableTables =>
      _tables.where((table) => !table.isOccupied).toList();
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  Future<void> load({bool force = false}) async {
    if (_isLoading && !force) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _isOffline = false;
      _tables = await _remote.fetchTables();
    } on ApiException catch (error, stack) {
      developer.log(
        'Gagal memuat meja: $error',
        name: 'TableProvider',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      _errorMessage = 'Gagal memuat meja: ${error.message}';
      _isOffline = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tandai meja sebagai terisi setelah checkout sukses.
  Future<void> occupy(String id) async {
    try {
      await _remote.occupyTable(id);
      _tables = _tables
          .map((table) => table.id == id
              ? DiningTable(
                  id: table.id,
                  number: table.number,
                  capacity: table.capacity,
                  isOccupied: true,
                )
              : table)
          .toList();
      notifyListeners();
    } on ApiException catch (error, stack) {
      developer.log(
        'Gagal menandai meja $id: $error',
        name: 'TableProvider',
        error: error,
        stackTrace: stack,
        level: 900,
      );
    }
  }
}
