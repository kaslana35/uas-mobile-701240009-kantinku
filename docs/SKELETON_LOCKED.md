# `[SKELETON_LOCKED]` — Kontrak Kerangka KantinKu v5

> Dikunci pada Hari 1 (12 Des 2026) sebelum implementasi logika.
> Urutan implementasi: Layer 1 → 2 → 3 → 4 (bottom-up, agent-v5 §2.2).
> Perubahan skema/endpoint setelah ini wajib memicu `[PAUSE_FOR_USER_INPUT]` (agent-v5 §4.1).

---

## Layer 1 — Models & Utils

### `lib/models/menu_item.dart`
```dart
class MenuItem {
  final String id;
  final String name;
  final String category;              // 'Makanan' | 'Minuman' | 'Snack'
  final String stallId;               // id lapak pemilik menu
  final int price;                    // Rupiah, > 0
  final String? description;          // nullable sesuai DBML
  final String? imageUrl;             // path aset lokal, nullable sesuai DBML
  final double rating;                // read-only
  final int reviewCount;              // read-only
  final String? reviewPreview1;       // maks. 2 cuplikan, read-only
  final String? reviewPreview2;
  final bool isAvailable;             // false => badge "Habis"
  final bool isSynced;                // 0 = pending, 1 = tersinkron

  factory MenuItem.fromMap(Map<String, Object?> map);
  Map<String, Object?> toMap();
  factory MenuItem.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
  MenuItem copyWith({...});
}
```

### `lib/models/stall.dart`
```dart
class Stall {
  final String id;
  final String name;
  final String? ownerName;
  final String? location;
  final bool isAvailable;
  final bool isSynced;
  final DateTime updatedAt;

  factory Stall.fromMap(Map<String, Object?> map);
  Map<String, Object?> toMap();
  factory Stall.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
  Stall copyWith({...});
}
```

### `lib/models/cart_item.dart`
```dart
class CartItem {
  final MenuItem menu;
  final int quantity;                 // >= 1
  final String note;                  // opsional

  factory CartItem.fromMap(Map<String, Object?> map, MenuItem menu);
  Map<String, Object?> toMap();
  factory CartItem.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}
```

### `lib/models/order_summary.dart`
```dart
class OrderSummary {
  final String id;                    // ORD-yyyyMMdd-xxx
  final String clientOrderId;         // UUID unik dari perangkat (anti-duplikat retry)
  final String customerName;
  final int totalItems;
  final int totalPrice;
  final String paymentMethod;         // 'tunai' | 'qris'
  final String paymentStatus;         // 'Menunggu Pembayaran di Kantin' | 'Lunas (QRIS)'
  final bool isSynced;
  final DateTime createdAt;
  final List<CartItem> items;

  factory OrderSummary.fromMap(Map<String, Object?> orderMap, List<Map<String, Object?>> itemMaps);
  Map<String, Object?> toMap();
  List<Map<String, Object?>> toItemMaps();
  factory OrderSummary.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}
```

### `lib/utils/price_calculator.dart`
```dart
class PriceCalculator {
  static int subtotal({required int unitPrice, required int quantity});
  static int totalItems(Iterable<CartItem> items);
  static int totalPrice(Iterable<CartItem> items);
  static int totalFromCartItems(Iterable<CartItem> items); // alias deterministik
  static String formatRupiah(int amount);                  // "Rp 15.000"
}
```

---

## Layer 2 — Services & Repository

### `lib/services/local_db_service.dart`
```dart
class LocalDbService {
  LocalDbService({Database? database});     // injectable untuk test
  Future<Database> get database;

  Future<void> init();                      // CREATE TABLE menus, orders, order_items
  Future<List<MenuItem>> getMenus();
  Future<MenuItem?> getMenu(String id);
  Future<void> upsertMenus(List<MenuItem> menus);
  Future<void> insertMenu(MenuItem menu);   // isSynced = 0
  Future<void> updateMenu(MenuItem menu);   // isSynced = 0
  Future<void> deleteMenu(String id);
  Future<void> markMenuSynced(String id);
  Future<List<MenuItem>> getPendingMenus();
  // Tombstone offline (Hari 3, disetujui pengguna)
  Future<List<String>> getPendingDeleteIds();
  Future<void> markPendingDelete(String id);

  Future<void> saveOrder(OrderSummary order); // order + item-item dalam 1 transaction
  Future<void> markOrderSynced(String id);
  Future<List<OrderSummary>> getOrders();
  Future<OrderSummary?> getOrder(String id);
}
```

### `lib/services/remote_api_service.dart`
```dart
class ApiException implements Exception {
  final int? statusCode;
  final String message;
}

class RemoteApiService {
  RemoteApiService({http.Client? client, String? baseUrl});
  static String get defaultBaseUrl =>
      const String.fromEnvironment('KANTINKU_API_BASE_URL',
          defaultValue: 'http://10.0.2.2:3001');

  Future<List<MenuItem>> fetchMenus();
  Future<MenuItem> createMenu(MenuItem menu);
  Future<MenuItem> updateMenu(MenuItem menu);
  Future<void> deleteMenu(String id);
  Future<void> sendOrder(OrderSummary order);
}
```

### `lib/repositories/menu_repository.dart`
```dart
class MenuRepository {
  MenuRepository({required LocalDbService local, required RemoteApiService remote});

  Future<List<MenuItem>> getCachedMenus(); // baca SQLite instan, tanpa sync
  Future<List<MenuItem>> loadMenus();   // cache dulu, lalu sync latar belakang
  Future<bool> syncMenus();             // true = online, false = offline
  Future<void> createMenu(MenuItem menu);
  Future<void> updateMenu(MenuItem menu);
  Future<void> deleteMenu(String id);
  Future<void> submitOrder(OrderSummary order);
  Future<List<OrderSummary>> getOrders();
}
```

---

## Layer 3 — Providers

### `lib/providers/stall_provider.dart`
```dart
class StallProvider extends ChangeNotifier {
  List<Stall> get stalls;
  bool isOffline;
  String? errorMessage;

  Future<void> load({bool force = false});
  Future<void> refresh();
  Future<void> retry();
  Future<bool> addStall(Stall stall);
  Future<bool> editStall(Stall stall);
  Future<bool> removeStall(String id);
}
```

### `lib/providers/menu_provider.dart`
```dart
enum MenuStatus { initial, loading, ready, empty, error }

class MenuProvider extends ChangeNotifier {
  MenuProvider(this._repository);

  MenuStatus status;
  String? errorMessage;
  bool isOffline;
  String searchQuery;
  String selectedCategory;             // 'Semua' | 'Makanan' | 'Minuman' | 'Snack'
  String selectedStallId;              // 'Semua' | id lapak

  List<MenuItem> get menus;             // sudah difilter kategori + pencarian + lapak
  List<MenuItem> get allMenus;

  Future<void> load();
  Future<void> refresh();
  Future<void> retry();
  void setSearch(String query);
  void setCategory(String category);
  void setStall(String stallId);
  Future<bool> addMenu(MenuItem menu);
  Future<bool> editMenu(MenuItem menu);
  Future<bool> removeMenu(String id);
}
```

### `lib/providers/cart_provider.dart`
```dart
class CartProvider extends ChangeNotifier {
  List<CartItem> get items;
  int get itemCount;
  int get totalItems;
  int get totalPrice;
  String paymentMethod;                 // 'tunai' | 'qris'
  String customerName;
  bool isSubmitting;                    // guard double-tap checkout

  Future<void> addItem(MenuItem menu, {int quantity = 1, String note = ''});
  void updateQuantity(String menuId, int delta);
  void updateNote(String menuId, String note);
  void removeItem(String menuId);
  void clear();
  void setPaymentMethod(String method);
  void setCustomerName(String name);
  Future<OrderSummary?> placeOrder();
}
```

---

## Layer 4 — Routes & Screens

| Route | Widget | Peran |
|---|---|---|
| `/` | `CatalogScreen` | Pembeli — katalog, search, filter kategori & lapak, banner online/offline, tombol Sync |
| `/menu` | `MenuDetailScreen` | Pembeli — argumen `MenuItem`; stok habis, rating/ulasan, catatan, sticky bar |
| `/cart` | `CartScreen` | Pembeli — keranjang + metode pembayaran |
| `/order-summary` | `OrderSummaryScreen` | Pembeli — argumen `OrderSummary`; struk & status sync |
| `/orders` | `OrderHistoryScreen` | Pembeli — riwayat dari SQLite |
| `/profile` | `ProfileScreen` | Profil + pintu masuk mode pengelola |
| `/manage-menu` | `ManageMenuScreen` | Pengelola — CRUD menu + validasi + dialog hapus |
| `/manage-stalls` | `ManageStallScreen` | Pengelola — CRUD lapak + validasi + dialog hapus |

`lib/widgets/app_bottom_nav.dart` — `BottomNavigationBar` 4 tab: **Menu** (`/`), **Keranjang** (`/cart`), **Riwayat** (`/orders`), **Profil** (`/profile`). Halaman Detail/Struk adalah sub-page tanpa bottom nav. Mode Pengelola diakses dari Profil.

---

## Kontrak REST API (json-server)

Base URL: `String.fromEnvironment('KANTINKU_API_BASE_URL', defaultValue: 'http://10.0.2.2:3001')`

| Method | Endpoint | Fungsi |
|---|---|---|
| `GET` | `/menus` | Sync katalog |
| `GET` | `/stalls` | Sync daftar lapak |
| `GET` | `/orders` | Riwayat (opsional) |
| `POST` | `/menus` | Tambah menu |
| `PUT` | `/menus/:id` | Ubah menu |
| `DELETE` | `/menus/:id` | Hapus menu |
| `POST` | `/stalls` | Tambah lapak |
| `PUT` | `/stalls/:id` | Ubah lapak |
| `DELETE` | `/stalls/:id` | Hapus lapak |
| `POST` | `/orders` | Kirim pesanan + `items[]` |

Timeout: 8 detik. Sukses = HTTP 200/201 → `isSynced = 1`; gagal → `isSynced = 0` + banner offline/error.

## Skema SQLite (4 tabel)

`stalls(id TEXT PK, name, owner_name, location, is_available INTEGER DEFAULT 1, is_synced INTEGER DEFAULT 0, pending_delete INTEGER DEFAULT 0, updated_at TEXT)`

`menus(id TEXT PK, name, category, stall_id TEXT FK RESTRICT, price, description, image_url, rating REAL DEFAULT 4.8, review_count INTEGER DEFAULT 0, review_preview_1 TEXT, review_preview_2 TEXT, is_available INTEGER DEFAULT 1, is_synced INTEGER DEFAULT 0, pending_delete INTEGER DEFAULT 0, updated_at TEXT)`

> `pending_delete` adalah tombstone cache lokal untuk hapus offline; tidak dikirim ke REST API. `deleteMenu`gagal karena FK `RESTRICT` juga ditandai tombstone agar baris tetap tersembunyi.

`orders(id TEXT PK, client_order_id TEXT, customer_name, total_items, total_price, payment_method, payment_status, is_synced INTEGER DEFAULT 0, created_at TEXT)`

`order_items(id INTEGER PK AUTOINCREMENT, order_id TEXT FK CASCADE, menu_id TEXT FK RESTRICT, menu_name, unit_price, quantity, subtotal, note TEXT)`

> Catatan: `review_preview_1` / `review_preview_2` ditambahkan di Hari 1 untuk memenuhi agent-v5 §1.3; DBML v2 dan ERD ikut diperbarui.
