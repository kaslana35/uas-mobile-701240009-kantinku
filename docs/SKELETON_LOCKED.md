# `[SKELETON_LOCKED]` — Kontrak Kerangka KantinKu v5

> Dikunci pada Hari 1 (12 Des 2026) sebelum implementasi logika.
> Urutan implementasi: Layer 1 → 2 → 3 → 4 (bottom-up, agent-v5 §2.2).
> Perubahan skema/endpoint setelah ini wajib memicu `[PAUSE_FOR_USER_INPUT]` (agent-v5 §4.1).

---

## Layer 1 — Models & Utils

### `lib/models/auth_user.dart` (v7 — login pengelola)
```dart
class AuthUser {
  static const String roleAdmin = 'admin';
  static const String rolePemilikLapak = 'pemilik_lapak';
  final String token;
  final String role;
  final String displayName;
  final String stallId;

  bool get isAdmin;
  bool get isPemilikLapak;
  bool get canManageMenu;
  bool get canManageStalls;

  factory AuthUser.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}
```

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

  String? authToken;
  Future<AuthUser> login(String username, String password);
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

### `lib/providers/auth_provider.dart` (v7)
```dart
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._remote);
  AuthUser? get user;
  bool get isLoggedIn;
  bool get isLoading;
  String? get errorMessage;

  Future<void> restore();  // SharedPreferences
  Future<bool> login(String username, String password);
  Future<void> logout();
}
```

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

## Layer 4 — Routes & Screens (Flutter)

| Route | Widget | Peran |
|---|---|---|
| `/` | `MainShell(initialIndex: 0)` → `CatalogScreen` | Mahasiswa: katalog, search, filter kategori & lapak, pull-to-refresh, error + Coba Lagi |
| `/menu` | `MenuDetailScreen` | Argumen `MenuItem`: stok habis, rating/ulasan, jumlah, **Permintaan untuk pemilik (opsional)** |
| `/cart` | `MainShell(initialIndex: 1)` → `CartScreen` | Keranjang, pilih meja kosong + metode pembayaran (`tunai`/`qris`) |
| `/order-summary` | `OrderSummaryScreen` | Argumen `OrderSummary`: pill `orderStatus`, info pembayaran, daftar item, nomor meja |
| `/orders` | `MainShell(initialIndex: 2)` → `OrderHistoryScreen` | Riwayat pesanan perangkat ini, chip status, tombol **Selesai Makan** |

`lib/widgets/app_bottom_nav.dart` — `BottomNavigationBar` 3 tab: **Menu** (`/`), **Keranjang** (`/cart`), **Riwayat** (`/orders`). Tab **Profil** dan route `/login`, `/manage-menu`, `/manage-stalls` dihapus dari app; pengelolaan dipindah ke web panel `kantin_backend/public/`.

---

## Kontrak REST API (Express + `node:sqlite`)

Base URL: `String.fromEnvironment('KANTINKU_API_BASE_URLS')` (dipisah koma, dicoba berurutan; fallback `127.0.0.1`, `localhost`, `10.0.2.2`). Timeout 3 detik per kandidat. Sukses = HTTP 200/201; gagal jaringan → state error + **Coba Lagi** (REST-only, tanpa cache offline).

| Method | Endpoint | Otorisasi | Fungsi |
|---|---|---|---|
| `POST` | `/login` | Publik | `{username, password}` → `{token, username, role, displayName, stallId}` (verifikasi hash `scrypt`) |
| `POST` | `/register` | Publik | Daftar Pemilik Lapak + buat lapak baru → token (role dipaksa `pemilik_lapak`) |
| `GET` | `/menus`, `/stalls`, `/orders`, `/tables` | Publik | Baca data |
| `GET` | `/reports/revenue` | Admin / Pemilik Lapak | Pendapatan lunas/belum lunas per lapak |
| `POST` | `/orders` | Publik (Mahasiswa) | Kirim pesanan + `items[]` (termasuk `note`) + `clientOrderId` anti-duplikat |
| `POST` | `/orders/:id/finish` | Publik (`clientOrderId` cocok) | Set `Selesai` + bebaskan meja |
| `PUT`, `PATCH` | `/orders/:id` | Admin / Pemilik Lapak | Update `orderStatus` atau `paymentStatus` |
| `POST` | `/upload` | Bearer token | Upload foto menu PNG/JPG/WEBP (maks 5 MB) → `{url}` |
| `POST`, `PUT`, `DELETE` | `/menus`, `/menus/:id` | Bearer token | Admin: semua; Pemilik Lapak: `stallId` sendiri |
| `POST`, `PUT`, `DELETE` | `/stalls`, `/stalls/:id` | Bearer token | Admin: semua; Pemilik Lapak: `PUT` profil sendiri |
| `PUT`, `PATCH` | `/tables/:id` | Publik (`isOccupied` saja) / Admin (semua) | Occupancy checkout & kelola meja |

`401` bila tanpa token / sesi berakhir (24 jam), `403` di luar wewenang, `400` untuk validasi input (nama wajib, harga ≥ 0, `imageUrl` http(s) atau `/uploads/...`, username unik, password 6–128 karakter).

## Penyimpanan (SQLite permanen)

File `kantin_backend/db.sqlite` (WAL). Tabel: `stalls`, `menus`, `tables`, `users`, `orders`. Index: `orders(clientOrderId)`, `orders(orderStatus, createdAt)`, `menus(stallId)`.

| Tabel | Kolom utama |
|---|---|
| `orders` | `id, clientOrderId, tableId, customerName, totalItems, totalPrice, paymentMethod, paymentStatus, orderStatus, isSynced, createdAt, items[]` |
| `users` | `id, username, password (scrypt$salt$hash), role, displayName, stallId` |

Status pesanan: `Diterima → Diproses → Siap Diambil → Selesai` (atau `Dibatalkan`). Auto-selesai 45 menit saat data order diakses, meja ikut dibebaskan.

## Web panel pengelola

`kantin_backend/public/` dilayani Express di `/` (modular per fitur: `features/login`, `register`, `revenue`, `orders`, `menus` + `menu-form`, `tables`, `stalls` + `stall-form`). Header desktop menampilkan fitur + username + Logout; mobile memakai drawer dengan animasi & focus trap. Aset statis memakai `Cache-Control: no-cache` + ETag.