import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../models/menu_item.dart';
import '../models/stall.dart';
import '../repositories/menu_repository.dart';
import '../services/remote_api_service.dart';

enum MenuStatus { initial, loading, ready, empty, error }

/// State katalog: cache instan, sinkronisasi latar belakang, pencarian &
/// filter kategori. Tidak ada query/HTTP di Widget.build().
class MenuProvider extends ChangeNotifier {
  final MenuRepository _repository;

  MenuProvider(this._repository);

  MenuStatus _status = MenuStatus.initial;
  String? _errorMessage;
  bool _isOffline = false;
  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String _selectedStall = 'Semua';
  List<MenuItem> _allMenus = [];
  List<Stall> _stalls = [];

  MenuStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isOffline => _isOffline;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get selectedStall => _selectedStall;
  List<MenuItem> get allMenus => List.unmodifiable(_allMenus);
  List<Stall> get stalls => List.unmodifiable(_stalls);

  /// Nama lapak untuk id tertentu (kosong bila tidak ditemukan).
  String stallName(String id) =>
      _stalls.where((stall) => stall.id == id).map((stall) => stall.name).firstOrNull ??
      '';

  /// Daftar menu setelah filter kategori dan pencarian nama.
  List<MenuItem> get menus {
    final query = _searchQuery.trim().toLowerCase();
    return _allMenus.where((menu) {
      final categoryMatch =
          _selectedCategory == 'Semua' || menu.category == _selectedCategory;
      final searchMatch =
          query.isEmpty || menu.name.toLowerCase().contains(query);
      final stallMatch =
          _selectedStall == 'Semua' || menu.stallId == _selectedStall;
      return categoryMatch && searchMatch && stallMatch;
    }).toList();
  }

  Future<void> load({bool force = false}) async {
    if (_isLoading && !force) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Tampilkan cache lebih dulu agar UI tidak kosong saat loading.
      _stalls = await _repository.getStalls();
      _allMenus = await _repository.getCachedMenus();
      _status = _allMenus.isEmpty ? MenuStatus.loading : MenuStatus.ready;
      notifyListeners();

      final online = await _repository.syncMenus();
      _isOffline = !online;
      _stalls = await _repository.getStalls();
      _allMenus = await _repository.getCachedMenus();
      _status = _allMenus.isEmpty ? MenuStatus.empty : MenuStatus.ready;
    } on ApiException catch (error, stack) {
      _rememberError('Gagal sinkronisasi: ${error.message}', error, stack);
    } on RepositoryException catch (error, stack) {
      _rememberError(error.message, error, stack);
    } on Object catch (error, stack) {
      _rememberError('Gagal memuat menu: $error', error, stack);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sync selalu memaksa percobaan baru agar tombol Sync bekerja walau
  /// load sebelumnya sedang berjalan (write SQLite sudah diserialisasi).
  Future<void> refresh() => load(force: true);

  Future<void> retry() => load(force: true);

  void setSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setStall(String stallId) {
    _selectedStall = stallId;
    notifyListeners();
  }

  Future<bool> addStall(Stall stall) =>
      _mutate(() => _repository.createStall(stall));

  Future<bool> editStall(Stall stall) =>
      _mutate(() => _repository.updateStall(stall));

  Future<bool> removeStall(String id) =>
      _mutate(() => _repository.deleteStall(id));

  Future<bool> addMenu(MenuItem menu) =>
      _mutate(() => _repository.createMenu(menu));

  Future<bool> editMenu(MenuItem menu) =>
      _mutate(() => _repository.updateMenu(menu));

  Future<bool> removeMenu(String id) =>
      _mutate(() => _repository.deleteMenu(id));

  Future<bool> _mutate(Future<void> Function() action) async {
    _errorMessage = null;
    try {
      await action();
      _isOffline = !(await _repository.syncMenus());
      _stalls = await _repository.getStalls();
      _allMenus = await _repository.getCachedMenus();
      _status = _allMenus.isEmpty ? MenuStatus.empty : MenuStatus.ready;
      notifyListeners();
      return true;
    } on ApiException catch (error, stack) {
      _rememberError('Operasi menu gagal: ${error.message}', error, stack);
      return false;
    } on RepositoryException catch (error, stack) {
      _rememberError(error.message, error, stack);
      return false;
    } on Object catch (error, stack) {
      _rememberError('Operasi menu gagal: $error', error, stack);
      return false;
    }
  }

  void _rememberError(String message, Object error, StackTrace stack) {
    developer.log(
      message,
      name: 'MenuProvider',
      error: error,
      stackTrace: stack,
      level: 900,
    );
    _errorMessage = message;
    _status = MenuStatus.error;
  }
}
