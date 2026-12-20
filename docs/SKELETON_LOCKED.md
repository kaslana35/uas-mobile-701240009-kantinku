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

### `lib/services/remote_api_service.dart`
```dart
class ApiException implements Exception {
  final int? statusCode;
  final String message;
}

class RemoteApiService {
  RemoteApiService({http.Client? client, String? baseUrl});
  static List<String> parseUrls(String raw);
  static List<String> get configuredBaseUrls; // KANTINKU_API_BASE_URLS -> ...

  Future<List<MenuItem>> fetchMenus();
  Future<List<Stall>> fetchStalls();
  Future<List<OrderSummary>> fetchOrders();
  Future<MenuItem> createMenu(MenuItem menu);
  Future<MenuItem> updateMenu(MenuItem menu);
  Future<void> deleteMenu(String id);
  Future<Stall> createStall(Stall stall);
  Future<Stall> updateStall(Stall stall);
  Future<void> deleteStall(String id);
  Future<void> sendOrder(OrderSummary order);
}
```

### `lib/repositories/menu_repository.dart`
```dart
class MenuRepository {
  MenuRepository({required RemoteApiService remote});

  Future<List<MenuItem>> getCachedMenus(); // fetch REST API
  Future<List<MenuItem>> loadMenus();
  Future<List<Stall>> getStalls();
  Future<bool> syncMenus();             // true = sukses, false = gagal jaringan
  Future<bool> syncStalls();
  Future<void> createMenu(MenuItem menu);
  Future<void> updateMenu(MenuItem menu);
  Future<void> deleteMenu(String id);
  Future<void> createStall(Stall stall);
  Future<void> updateStall(Stall stall);
  Future<void> deleteStall(String id);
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

Timeout 3 detik per kandidat URL. Sukses = HTTP 200/201; gagal jaringan → state error + tombol Coba Lagi.

## Penyimpanan (REST-only)

Tidak ada tabel SQLite. Penyimpanan permanen memakai endpoint `json-server`:

| Endpoint | Koleksi |
|---|---|
| `/stalls` | `id, name, ownerName, location, isAvailable, isSynced, updatedAt` |
| `/menus` | `id, name, category, stallId, price, description, imageUrl, rating, reviewCount, reviewPreview1, reviewPreview2, isAvailable, isSynced, updatedAt` |
| `/orders` | `id, clientOrderId, customerName, totalItems, totalPrice, paymentMethod, paymentStatus, isSynced, createdAt, items[]` |

