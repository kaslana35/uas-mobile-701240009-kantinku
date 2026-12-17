# `agent.md` — Aturan Operasional AI Coding Agent: **KantinKu** (v5 — REST API + SQLite)

Dokumen ini adalah kontrak operasional (*guardrails*) bagi AI coding agent dalam membangun aplikasi **KantinKu** (Katalog Menu Kantin) berbasis **Flutter 3.x / Dart 3.x (Material 3)** dengan arsitektur **Hybrid (REST API + SQLite)** dan **Provider** (tanpa Firebase).

---

## 1. Epistemic & Attentional Gating (Pemisahan Sinyal & Aturan Keras)

### 1.1 Zero Fluff & Signal Isolation
* Fokus penuh pada spesifikasi teknis **KantinKu** dan ketentuan wajib **UAS Pemrograman Mobile SI 5**.
* Jangan menambahkan fitur di luar ruang lingkup MVP kecuali diminta secara eksplisit (hindari *over-engineering* seperti *payment gateway* asli, login kompleks, form kirim ulasan penuh, atau sinkronisasi konflik multi-perangkat).

### 1.2 Pembagian Tanggung Jawab Arsitektur & Peran Pengguna
1. **REST API (`RemoteApiService` — Backend Utama *Online*):** Berperan sebagai sumber data *online* untuk mengambil daftar menu, operasi CRUD menu, dan mengirim pesanan dalam format JSON (`fromJson`/`toJson`).
2. **SQLite (`LocalDbService` — *Cache* Lokal & Ketahanan *Offline*):** Menyimpan salinan (*cache*) daftar menu dan riwayat pesanan di perangkat (`fromMap`/`toMap`) agar aplikasi tetap berjalan lancar tanpa *crash* saat koneksi terputus (*offline*).
3. **Dua Peran Pengguna via Bottom Navigation (Tanpa Login):**
   * Navigasi utama memakai `BottomNavigationBar` dengan 4 tab: **Menu, Keranjang, Riwayat, Profil**.
   * **Mode Pembeli (Mahasiswa):** Katalog Menu, Keranjang, Riwayat Pesanan, Profil.
   * **Mode Pengelola (Admin):** diakses dari halaman **Profil** lewat tautan **Kelola Menu** dan **Kelola Lapak** (CRUD keduanya).
   * Katalog dapat difilter per **lapak**; setiap menu dimiliki satu lapak.
4. **Closed-World Payment & Order State:**
   * Metode pembayaran hanya memiliki dua nilai valid: `tunai` (*Bayar di Kantin*) dan `qris` (*QRIS / E-Wallet Simulasi*).
   * Status pembayaran hanya boleh bernilai tegas: `Menunggu Pembayaran di Kantin` (untuk `tunai`) atau `Lunas (QRIS)` (setelah konfirmasi simulasi `qris`).
5. **Sync Integrity:** Setiap perubahan data menu atau pesanan di SQLite yang belum terkirim ke REST API wajib ditandai (`isSynced = 0`), dan berubah menjadi `isSynced = 1` hanya setelah respons sukses (HTTP 200/201) dari REST API.
6. **Deterministic Pricing:** Perhitungan subtotal, total item, dan total bayar harus bersifat deterministik dan terisolasi di fungsi Dart murni (`utils/price_calculator.dart`), bukan di dalam UI.

### 1.3 Spesifikasi Khusus Layar Detail Menu (`MenuDetailScreen`)
* **Status Ketersediaan (`isAvailable`):** Jika `isAvailable == false` (`0`), tampilkan lencana **"Habis"**, nonaktifkan tombol aksi utama (*disabled*), dan ubah label tombol menjadi **"Stok Habis"**.
* **Rating & Ulasan Ringkas (*Read-Only*):** Tampilkan nilai `rating` (misal `★ 4.8`) dan `reviewCount` (misal `24 ulasan`) dari `MenuItem` serta maksimal 2 cuplikan ulasan *read-only* tanpa menambah tabel database `reviews` baru.
* **Catatan Pembeli & Sticky Bottom Bar:** Sediakan input catatan opsional pada `CartItem` (misal *"Tidak pedas / es sedikit"*), pengatur jumlah (`- / +`), dan tombol **Tambah ke Keranjang** yang menampilkan pratinjau subtotal secara langsung dari `PriceCalculator`.

### 1.4 Negative Constraint Boundaries (Larangan Keras / Anti-Pattern)
AI coding agent **DILARANG KERAS**:
1. Menaruh *query* SQLite, panggilan HTTP REST API, atau perhitungan harga di dalam `Widget.build()`.
2. Menggunakan tipe `dynamic` pada model domain (`MenuItem`, `CartItem`, `OrderSummary`). Semua model wajib bertipe ketat (*null-safe*) dan memiliki metode `fromMap`/`toMap` (SQLite) serta `fromJson`/`toJson` (REST API).
3. Menelan *error* secara diam-diam dengan `catch (_) {}`. Semua kegagalan jaringan (timeout, HTTP 4xx/5xx) atau error database wajib ditangkap, dicatat, dan dipetakan ke state UI (`error` atau banner `Mode Offline`).
4. Menghapus data menu secara langsung tanpa menampilkan **dialog konfirmasi hapus** terlebih dahulu.
5. Mengunggah file konfigurasi sensitif (kunci API REST, file `.env`, atau `build/`) ke repositori GitHub publik. Pastikan selalu masuk ke `.gitignore`.
6. Menggunakan `setState` untuk state lintas halaman (katalog menu dan keranjang wajib dikelola lewat `Provider`).

---

## 2. Structural Decomposition (Skeleton-First & Bottom-Up)

### 2.1 Skeleton-of-Thought (SoT) Gate
Sebelum menulis implementasi logika atau widget Flutter pada modul baru:
1. Keluarkan terlebih dahulu kerangka kontraknya saja: nama *class*, properti model, *method signature* pada `Service` / `Repository` / `Provider`, dan daftar *route* halaman.
2. Kunci kerangka tersebut dengan penanda `[SKELETON_LOCKED]` sebelum mengisi detail implementasi.

### 2.2 Least-to-Most Topological Order
Pembangunan kode wajib mengikuti urutan ketergantungan dari bawah ke atas (*bottom-up*):
1. **Layer 1 (`models/` & `utils/`):** Entitas data (`MenuItem` dengan `rating` & `reviewCount`, `CartItem` dengan `note`, `OrderSummary`) + `PriceCalculator` (Dart murni).
2. **Layer 2 (`services/` & `repositories/`):** `LocalDbService` (SQLite), `RemoteApiService` (HTTP REST API), dan `MenuRepository` (pengatur *hybrid fallback* SQLite + REST API).
3. **Layer 3 (`providers/`):** `MenuProvider` (state `loading`, `empty`, `error`, `isOffline`, pencarian & filter kategori) dan `CartProvider` (keranjang, catatan, metode pembayaran, ringkasan pesanan).
4. **Layer 4 (`widgets/` & `screens/`):** Komponen UI *reusable* (termasuk `AppDrawer` pemisah Mode Pembeli & Mode Pengelola) dan minimal 5 halaman terhubung navigasi (`CatalogScreen`, `MenuDetailScreen`, `CartScreen`, `OrderSummaryScreen`, `ManageMenuScreen`).

---

## 3. Deterministic Offloading & Adversarial Verification

### 3.1 Pure Dart Offloading & Mandatory Unit Test
* Logika perhitungan harga dan konversi model (`fromMap`/`toMap`, `fromJson`/`toJson`) wajib diuji melalui `flutter test` di folder `test/`.
* Setiap perubahan kode wajib lolos `flutter analyze` tanpa *error*.

### 3.2 Pre-Mortem Edge Cases (Skenario Uji Sebelum Modul Selesai)
Sebelum menyatakan sebuah fitur selesai, AI wajib memverifikasi skenario kegagalan berikut:
1. **Offline Saat Buka Aplikasi:** REST API gagal dijangkau atau timeout -> aplikasi tidak *crash*, data tetap muncul dari SQLite, banner *"Mode Offline (Cache)"* tampil.
2. **Cache SQLite Kosong & Offline:** Aplikasi menampilkan state `empty` / `error` yang ramah dengan tombol *Coba Lagi*.
3. **Menu Stok Habis (`isAvailable == false`):** Tombol *Tambah ke Keranjang* di `MenuDetailScreen` nonaktif dan menampilkan *"Stok Habis"*.
4. **Validasi Form CRUD:** Input nama menu kosong, harga `0` atau negatif, atau huruf pada kolom harga -> form menolak simpan dan menampilkan pesan validasi.
5. **Keranjang Kosong & Double-Tap Checkout:** Tombol buat pesanan dicegah saat keranjang kosong, dan menekan tombol konfirmasi pesanan dua kali berturut-turut tidak boleh menghasilkan dua pesanan ganda.

---

## 4. Metacognitive Interrupts (Human-in-the-Loop) & Context Lifecycle

### 4.1 Pause Conditions (`[PAUSE_FOR_USER_INPUT]`)
AI wajib berhenti dan meminta keputusan pengguna apabila:
* Terjadi perubahan skema tabel SQLite atau kontrak endpoint/format JSON REST API yang memengaruhi data yang sudah ada.
* `flutter analyze` atau `flutter test` gagal berulang kali pada modul yang sama.

### 4.2 State Compression
Setiap akhir fase pengerjaan, rangkum perubahan file, status tes, dan pesan *commit* Git yang siap dijalankan agar konteks pengembangan tetap ringkas dan terarah.
