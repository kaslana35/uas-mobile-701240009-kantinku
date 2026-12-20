import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../models/stall.dart';
import '../repositories/menu_repository.dart';
import '../services/remote_api_service.dart';

/// State khusus lapak: cache SQLite + sinkron REST API + CRUD.
class StallProvider extends ChangeNotifier {
  final MenuRepository _repository;

  StallProvider(this._repository);

  List<Stall> _stalls = [];
  bool _isOffline = false;
  bool _isLoading = false;
  String? _errorMessage;

  List<Stall> get stalls => List.unmodifiable(_stalls);
  bool get isOffline => _isOffline;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load({bool force = false}) async {
    if (_isLoading && !force) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _stalls = await _repository.getStalls();
      notifyListeners();

      final online = await _repository.syncStalls();
      _isOffline = !online;
      _stalls = await _repository.getStalls();
    } on ApiException catch (error, stack) {
      _remember('Gagal sinkronisasi lapak: ${error.message}', error, stack);
    } on RepositoryException catch (error, stack) {
      _remember(error.message, error, stack);
    } on Object catch (error, stack) {
      _remember('Gagal memuat lapak: $error', error, stack);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => load(force: true);
  Future<void> retry() => load(force: true);

  Future<bool> addStall(Stall stall) =>
      _mutate(() => _repository.createStall(stall));

  Future<bool> editStall(Stall stall) =>
      _mutate(() => _repository.updateStall(stall));

  Future<bool> removeStall(String id) =>
      _mutate(() => _repository.deleteStall(id));

  Future<bool> _mutate(Future<void> Function() action) async {
    _errorMessage = null;
    try {
      await action();
      _isOffline = !(await _repository.syncStalls());
      _stalls = await _repository.getStalls();
      notifyListeners();
      return true;
    } on ApiException catch (error, stack) {
      _remember('Operasi lapak gagal: ${error.message}', error, stack);
      return false;
    } on RepositoryException catch (error, stack) {
      _remember(error.message, error, stack);
      return false;
    } on Object catch (error, stack) {
      _remember('Operasi lapak gagal: $error', error, stack);
      return false;
    }
  }

  void _remember(String message, Object error, StackTrace stack) {
    developer.log(
      message,
      name: 'StallProvider',
      error: error,
      stackTrace: stack,
      level: 900,
    );
    _errorMessage = message;
  }
}
