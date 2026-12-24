# `agent.md` — Aturan Operasional AI Coding Agent: **KantinKu** (v7 — REST API + login pengelola)

Dokumen ini adalah kontrak operasional (*guardrails*) bagi AI coding agent dalam membangun aplikasi **KantinKu** (Katalog Menu Kantin) berbasis **Flutter 3.x / Dart 3.x (Material 3)** dengan arsitektur **REST API** dan **Provider** (tanpa Firebase).

---

## 1. Epistemic & Attentional Gating (Pemisahan Sinyal & Aturan Keras)

### 1.1 Zero Fluff & Signal Isolation
* Fokus penuh pada spesifikasi teknis **KantinKu** dan ketentuan wajib **UAS Pemrograman Mobile SI 5** (tenggat **21 Desember 2026**).
* Jangan menambahkan fitur di luar ruang lingkup MVP UAS kecuali diminta secara eksplisit (hindari *over-engineering* seperti *payment gateway* asli, *framework* auth Laravel/Sanctum, QR meja, Laravel Filament, form kirim ulasan penuh, atau sinkronisasi konflik multi-perangkat). *Login sederhana via `POST /login` + token memori + `SharedPreferences` untuk Pemilik Lapak dan Admin sudah disetujui secara eksplisit.*

### 1.2 Pembagian Tanggung Jawab Arsitektur & Peran Pengguna
1. **REST API (`RemoteApiService` — Backend Utama *Online*):** Berperan sebagai sumber data *online* untuk mengambil dan mengelola daftar lapak (`/stalls`), daftar menu (`/menus`), dan mengirim pesanan (`/orders`) dalam format JSON (`fromJson`/`toJson`).
3. **Tiga Peran Pengguna via `BottomNavigationBar`:**
   * Navigasi utama **hanya** memakai `BottomNavigationBar` dengan 4 tab tetap: **Menu, Keranjang, Riwayat, Profil** (tanpa `Drawer`/`AppDrawer`).
   * **Mahasiswa (publik, tanpa login):** `CatalogScreen` (tab **Menu**), `CartScreen` (tab **Keranjang**), `OrderHistoryScreen` (tab **Riwayat**), `ProfileScreen` (tab **Profil**), serta sub-halaman `MenuDetailScreen` dan `OrderSummaryScreen`. Dapat melihat katalog, memilih meja kosong, memesan, dan melihat seluruh riwayatnya.
   * **Pemilik Lapak (login, terikat `stallId`):** login dari **Profil → Login Pengelola**; hanya dapat CRUD menu lapaknya, mengubah profil lapaknya, dan melihat pesanan yang memuat menu lapaknya. Tidak dapat memesan.
   * **Admin Kantin (login):** akses penuh CRUD menu & lapak, pengelolaan meja (`/tables`), serta seluruh pesanan. Tidak dapat memesan.
   * Route `/manage-menu` & `/manage-stalls` dijaga route guard; akun uji wajib dicantumkan di README dan laporan.
   * Katalog pada tab **Menu** dapat difilter per **lapak** (`stallId`) dan kategori; setiap menu dimiliki oleh satu lapak.
4. **Closed-World Payment & Order State:**
   * Metode pembayaran hanya memiliki dua nilai valid: `tunai` (*Bayar di Kantin*) dan `qris` (*QRIS / E-Wallet Simulasi*).
   * Status pembayaran hanya boleh bernilai tegas: `Menunggu Pembayaran di Kantin` (untuk `tunai`) atau `Lunas (QRIS)` (setelah konfirmasi simulasi `qris`).
5. **Sync Integrity & Retry Policy:**
   * Penyimpanan permanen hanya di REST API (`json-server`); tidak ada cache SQLite. Kegagalan jaringan menampilkan state error + tombol **Coba Lagi**.
   * Setiap `OrderSummary` wajib membawa **`clientOrderId` (UUID unik)** yang dibuat di perangkat; sebelum `POST /orders`, aplikasi mengecek `GET /orders?clientOrderId=` agar retry tidak menciptakan pesanan ganda.
   * Operasi tulis pada `/menus`, `/stalls`, dan `/tables` wajib membawa header `Authorization: Bearer <token>`; server menolak `401` tanpa token dan `403` bila di luar wewenang peran.
6. **Deterministic Pricing:** Perhitungan subtotal, total item, dan total bayar wajib bersifat deterministik dan terisolasi di fungsi Dart murni (`utils/price_calculator.dart`), bukan di dalam UI.

### 1.3 Spesifikasi Khusus Layar Detail Menu (`MenuDetailScreen`)
* **Status Ketersediaan (`isAvailable`):** Jika `isAvailable == false` (`0`), tampilkan lencana **"Habis"**, nonaktifkan tombol aksi utama (*disabled*), dan ubah label tombol menjadi **"Stok Habis"**.
* **Rating & Ulasan Ringkas (*Read-Only* / Data Contoh):** Tampilkan nilai `rating` (misal `4.8`) dan `reviewCount` (misal `24 ulasan`) dari `MenuItem` serta maksimal 2 cuplikan ulasan *read-only* tanpa menambah tabel database `reviews` baru. Tandai jelas di UI/Laporan sebagai **data contoh statis**, bukan ulasan asli pengguna.
* **Catatan Pembeli & Sticky Bottom Bar:** Sediakan input catatan opsional pada `CartItem` (misal *"Tidak pedas / es sedikit"*), pengatur jumlah (`- / +`), dan tombol **Tambah ke Keranjang** yang menampilkan pratinjau subtotal secara langsung dari `PriceCalculator`.

### 1.4 Negative Constraint Boundaries (Larangan Keras / Anti-Pattern)
AI coding agent **DILARANG KERAS**:
1. Menaruh *query* SQLite, panggilan HTTP REST API, atau perhitungan harga di dalam `Widget.build()`.
2. Menggunakan tipe `dynamic` pada model domain (`AuthUser`, `Stall`, `MenuItem`, `CartItem`, `OrderSummary`, `DiningTable`). Semua model wajib bertipe ketat (*null-safe*) dan memiliki metode `fromJson`/`toJson`.
3. Menelan *error* secara diam-diam dengan `catch (_) {}`. Semua kegagalan jaringan (timeout, HTTP 4xx/5xx) atau error database wajib ditangkap, dicatat, dan dipetakan ke state UI (`error` atau banner `Mode Offline`).
4. Menghapus data lapak atau menu secara langsung tanpa menampilkan **dialog konfirmasi hapus** terlebih dahulu (dan cek apakah lapak masih memiliki menu terkait sebelum dihapus).
5. Mengunggah file konfigurasi sensitif (kunci API REST, file `.env`, atau `build/`) ke repositori GitHub publik. Pastikan selalu masuk ke `.gitignore`.
6. Menggunakan `setState` untuk state lintas halaman (daftar lapak, katalog menu, dan keranjang wajib dikelola lewat `Provider`).
7. Membuat `AppDrawer` atau navigasi ganda yang bertentangan dengan `BottomNavigationBar` 4 tab.

---

## 2. Structural Decomposition (Skeleton-First & Bottom-Up)

### 2.1 Skeleton-of-Thought (SoT) Gate
Sebelum menulis implementasi logika atau widget Flutter pada modul baru:
1. Keluarkan terlebih dahulu kerangka kontraknya saja: nama *class*, properti model, *method signature* pada `Service` / `Repository` / `Provider`, dan daftar *route* halaman.
2. Kunci kerangka tersebut dengan penanda `[SKELETON_LOCKED]` sebelum mengisi detail implementasi.

### 2.2 Least-to-Most Topological Order
Pembangunan kode wajib mengikuti urutan ketergantungan dari bawah ke atas (*bottom-up*):
1. **Layer 1 (`models/` & `utils/`):**
   * `Stall` (`id`, `name`, `location`, `isOpen`, `isSynced`)
   * `MenuItem` (`id`, `stallId`, `name`, `category`, `description`, `price`, `rating`, `reviewCount`, `isAvailable`, `imageUrl`, `isSynced`)
   * `CartItem` (`menuItem`, `quantity`, `note`)
   * `OrderSummary` (`clientOrderId`, `orderCode`, `customerName`, `paymentMethod`, `paymentStatus`, `items`, `totalAmount`, `createdAt`, `isSynced`)
   * `PriceCalculator` (Dart murni)
2. **Layer 2 (`services/` & `repositories/`):**
   * `LocalDbService` (SQLite tabel `stalls`, `menus` [FK `stall_id`], `orders`, `order_items`)
   * `RemoteApiService` (HTTP REST API `/stalls`, `/menus`, `/orders`)
   * `MenuRepository` (pengatur *hybrid fallback* SQLite + REST API & *sync* `isSynced = 0`)
3. **Layer 3 (`providers/`):**
   * `StallProvider` (daftar lapak, CRUD lapak, status `isOffline`, `loading`/`empty`/`error`)
   * `MenuProvider` (katalog menu, filter lapak `selectedStallId`, filter kategori, pencarian teks, `loading`/`empty`/`error`/`isOffline`)
   * `CartProvider` (keranjang, catatan item, metode pembayaran, `OrderSummary`, riwayat pesanan)
4. **Layer 4 (`widgets/` & `screens/`):**
   * `AppBottomNav` (4 tab tetap: **Menu, Keranjang, Riwayat, Profil**) dan komponen UI *reusable*.
   * 8 layar terhubung navigasi: `CatalogScreen`, `MenuDetailScreen`, `CartScreen`, `OrderSummaryScreen`, `OrderHistoryScreen`, `ProfileScreen`, `ManageMenuScreen`, dan `ManageStallScreen`.

---

## 3. Deterministic Offloading & Adversarial Verification

### 3.1 Pure Dart Offloading & Mandatory Unit Test
* Logika perhitungan harga (`PriceCalculator`) dan konversi model (`fromMap`/`toMap`, `fromJson`/`toJson`) untuk `Stall`, `MenuItem`, dan `OrderSummary` wajib diuji melalui `flutter test` di folder `test/`.
* Setiap perubahan kode wajib lolos `flutter analyze` tanpa *error*.

### 3.2 Pre-Mortem Edge Cases (Skenario Uji Sebelum Modul Selesai)
Sebelum menyatakan sebuah fitur selesai, AI wajib memverifikasi skenario kegagalan berikut:
1. **Gagal Jaringan Saat Buka Aplikasi:** REST API gagal/timeout -> aplikasi tidak *crash*, menampilkan state *error* + tombol *Coba Lagi*.
2. **Data Kosong dari REST:** Aplikasi menampilkan state `empty` yang ramah dengan tombol *Coba Lagi*.
3. **Menu Stok Habis (`isAvailable == false`):** Tombol *Tambah ke Keranjang* di `MenuDetailScreen` nonaktif dan menampilkan *"Stok Habis"*.
4. **Validasi Form CRUD (Lapak & Menu):** Input nama kosong, `stallId` belum dipilih, harga `0` atau negatif, atau huruf pada kolom harga -> form menolak simpan dan menampilkan pesan validasi.
5. **Keranjang Kosong & Double-Tap Checkout:** Tombol buat pesanan dicegah saat keranjang kosong, dan menekan tombol konfirmasi dua kali berturut-turut tidak menghasilkan pesanan ganda (`clientOrderId` unik + *loading guard*).
6. **Hapus Lapak yang Masih Punya Menu:** Tampilkan dialog konfirmasi atau peringatan agar tidak menyisakan data menu yatim (*orphan* `stall_id`).

---

## 4. Metacognitive Interrupts (Human-in-the-Loop) & Context Lifecycle

### 4.1 Pause Conditions (`[PAUSE_FOR_USER_INPUT]`)
AI wajib berhenti dan meminta keputusan pengguna apabila:
* Terjadi perubahan kontrak endpoint/format JSON REST API yang memengaruhi data yang sudah ada.
* `flutter analyze` atau `flutter test` gagal berulang kali pada modul yang sama.

### 4.2 State Compression
Setiap akhir fase pengerjaan, rangkum perubahan file, status tes, dan pesan *commit* Git yang siap dijalankan agar konteks pengembangan tetap ringkas dan terarah.
