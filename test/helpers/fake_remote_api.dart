import 'package:kantinku/models/dining_table.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/models/stall.dart';
import 'package:kantinku/services/remote_api_service.dart';

/// REST API palsu untuk test — tidak membuka koneksi jaringan.
class FakeRemoteApiService extends RemoteApiService {
  final Map<String, MenuItem> menus = {};
  final Map<String, Stall> stalls = {};
  final List<OrderSummary> orders = [];
  final Map<String, DiningTable> tables = {};
  bool offline = false;

  FakeRemoteApiService() : super(client: null, baseUrl: 'http://test.local');

  void _check() {
    if (offline) throw const ApiException('offline');
  }

  @override
  Future<List<MenuItem>> fetchMenus() async {
    _check();
    return menus.values.toList();
  }

  @override
  Future<MenuItem> createMenu(MenuItem item) async {
    _check();
    menus[item.id] = item;
    return item;
  }

  @override
  Future<MenuItem> updateMenu(MenuItem item) async {
    _check();
    if (!menus.containsKey(item.id)) {
      throw ApiException('not found', statusCode: 404);
    }
    menus[item.id] = item;
    return item;
  }

  @override
  Future<void> deleteMenu(String id) async {
    _check();
    menus.remove(id);
  }

  @override
  Future<List<Stall>> fetchStalls() async {
    _check();
    return stalls.values.toList();
  }

  @override
  Future<Stall> createStall(Stall item) async {
    _check();
    stalls[item.id] = item;
    return item;
  }

  @override
  Future<Stall> updateStall(Stall item) async {
    _check();
    if (!stalls.containsKey(item.id)) {
      throw ApiException('not found', statusCode: 404);
    }
    stalls[item.id] = item;
    return item;
  }

  @override
  Future<void> deleteStall(String id) async {
    _check();
    stalls.remove(id);
  }

  @override
  Future<List<OrderSummary>> fetchOrders() async {
    _check();
    return orders;
  }

  @override
  Future<List<DiningTable>> fetchTables() async {
    _check();
    return tables.values.toList();
  }

  @override
  Future<void> occupyTable(String id) async {
    _check();
    final table = tables[id];
    if (table != null) {
      tables[id] = DiningTable(
        id: table.id,
        number: table.number,
        capacity: table.capacity,
        isOccupied: true,
      );
    }
  }

  @override
  Future<void> sendOrder(OrderSummary order) async {
    _check();
    orders.add(order);
  }
}
