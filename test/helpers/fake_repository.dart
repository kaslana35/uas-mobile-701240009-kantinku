import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/models/stall.dart';
import 'package:kantinku/repositories/menu_repository.dart';
import 'fake_remote_api.dart';

/// Repository in-memory untuk test provider — tidak menyentuh SQLite/HTTP.
class FakeMenuRepository extends MenuRepository {
  final Map<String, MenuItem> menus = {};
  final List<OrderSummary> orders = [];
  final List<Stall> stalls = [];
  bool offline = false;
  Object? syncError;
  Object? fetchError;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;

  FakeMenuRepository() : super(remote: FakeRemoteApiService());

  @override
  Future<List<MenuItem>> getCachedMenus() async {
    if (fetchError != null) throw fetchError!;
    return menus.values.toList();
  }

  @override
  Future<List<MenuItem>> loadMenus() async => getCachedMenus();

  @override
  Future<bool> syncMenus() async {
    if (syncError != null) throw syncError!;
    return !offline;
  }

  @override
  Future<void> createMenu(MenuItem menu) async {
    createCalls++;
    menus[menu.id] = menu;
  }

  @override
  Future<void> updateMenu(MenuItem menu) async {
    updateCalls++;
    menus[menu.id] = menu;
  }

  @override
  Future<void> deleteMenu(String id) async {
    deleteCalls++;
    menus.remove(id);
  }

  @override
  Future<void> submitOrder(OrderSummary order) async {
    orders.add(order);
  }

  @override
  Future<List<Stall>> getStalls() async {
    if (fetchError != null) throw fetchError!;
    return stalls;
  }

  @override
  Future<bool> syncStalls() async {
    if (syncError != null) throw syncError!;
    return !offline;
  }

  @override
  Future<void> createStall(Stall stall) async => stalls.add(stall);

  @override
  Future<void> updateStall(Stall stall) async {
    final index = stalls.indexWhere((item) => item.id == stall.id);
    if (index != -1) stalls[index] = stall;
  }

  @override
  Future<void> deleteStall(String id) async =>
      stalls.removeWhere((item) => item.id == id);

  @override
  Future<List<OrderSummary>> getOrders() async => orders;
}
