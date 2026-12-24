import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../models/menu_item.dart';
import '../repositories/menu_repository.dart';
import '../services/remote_api_service.dart';

enum MenuStatus { initial, loading, ready, empty, error }

/// State katalog: cache instan, sinkronisasi latar belakang, pencarian &
/// filter lapak/kategori. Tidak ada query/HTTP di Widget.build().
class MenuProvider extends ChangeNotifier {
  final MenuRepository _repository;

  MenuProvider(this._repository);

  MenuStatus _status = MenuStatus.initial;
  String? _errorMessage;
  bool _isOffline = false;
  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String _selectedStallId = 'Semua';
  List<MenuItem> _allMenus = [];

  MenuStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isOffline => _isOffline;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get selectedStallId => _selectedStallId;
  List<MenuItem> get allMenus => List.unmodifiable(_allMenus);

  List<MenuItem> get menus {
    final query = _searchQuery.trim().toLowerCase();
    return _allMenus.where((menu) {
      final categoryMatch =
          _selectedCategory == 'Semua' || menu.category == _selectedCategory;
      final searchMatch =
          query.isEmpty || menu.name.toLowerCase().contains(query);
      final stallMatch =
          _selectedStallId == 'Semua' || menu.stallId == _selectedStallId;
      return categoryMatch && searchMatch && stallMatch;
    }).toList();
  }

  Future<void> load({bool force = false}) async {
    if (_isLoading && !force) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _isOffline = false;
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
  /// load sebelumnya sedang berjalan.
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
    _selectedStallId = stallId;
    notifyListeners();
  }

  Future<bool> addMenu(MenuItem menu) =>
      _mutate(() => _repository.createMenu(menu));

  Future<bool> editMenu(MenuItem menu) =>
      _mutate(() => _repository.updateMenu(menu));

  Future<bool> removeMenu(String id) =>
      _mutate(() => _repository.deleteMenu(id));

  Future<String?> uploadImage({required List<int> bytes, required String filename}) async {
    try {
      return await _repository.uploadImage(bytes: bytes, filename: filename);
    } on ApiException catch (error, stack) {
      _rememberError('Upload gambar gagal: ${error.message}', error, stack);
      return null;
    } on Object catch (error, stack) {
      _rememberError('Upload gambar gagal: $error', error, stack);
      return null;
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    _errorMessage = null;
    try {
      _isOffline = false;
      await action();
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
    if (error is ApiException) _isOffline = true;
    _status = MenuStatus.error;
  }
}
