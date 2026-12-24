# `plan.md` — Peta Jalan Eksekusi Proyek **KantinKu** (v7 — REST API + login pengelola)

Dokumen ini disusun menggunakan pendekatan **Backcasting ($S_T \to S_0$)**, mengunci target akhir rilis v1.0 dan seluruh syarat penilaian **UAS Pemrograman Mobile SI 5** (batas pengumpulan **21 Desember 2026**), dengan arsitektur **REST API** (tanpa Firebase) serta tiga peran **Mahasiswa (publik)**, **Pemilik Lapak (login)**, dan **Admin Kantin (login)** melalui **`BottomNavigationBar` 4 tab**.

---

## 1. Target Akhir ($S_T$ — Definisi Selesai v1.0)

Aplikasi **KantinKu** dinyatakan siap kumpul apabila memenuhi seluruh poin berikut:
1. **Fungsionalitas Lengkap (Skor 4):**
   * **Navigasi Utama (`BottomNavigationBar` 4 tab — tanpa `AppDrawer`):** **Menu, Keranjang, Riwayat, Profil**.
   * **8 Layar Terhubung Navigasi** dan pengiriman data antarhalaman:
     1. `CatalogScreen` (tab **Menu**: status Online/Offline, pencarian, filter per **lapak** & kategori, daftar menu, tombol *Sync*).
     2. `MenuDetailScreen` (foto, kategori, badge Tersedia/Habis, rating & cuplikan ulasan *read-only* berlabel data contoh, deskripsi, input catatan pembeli opsional, *sticky bottom bar* pengatur jumlah `- / +` serta pratinjau subtotal langsung).
     3. `CartScreen` (tab **Keranjang**: daftar item & catatan, input nama pemesan opsional, pilih metode pembayaran **Bayar di Kantin (Tunai)** atau **QRIS / E-Wallet Simulasi**, buat pesanan dengan `clientOrderId`).
     4. `OrderSummaryScreen` (struk digital, status pembayaran, status simpan lokal/tersinkron REST API).
     5. `OrderHistoryScreen` (tab **Riwayat**: daftar pesanan dari REST API; Pemilik Lapak hanya melihat pesanan berisi menu lapaknya).
     6. `ProfileScreen` (tab **Profil**: status sesi, **Login/Logout Pengelola**, pintu masuk **Kelola Menu** serta **Kelola Lapak** untuk Admin).
     7. `ManageMenuScreen` (CRUD menu dengan dialog konfirmasi + form validasi; Pemilik Lapak hanya menu `stallId`-nya).
     8. `ManageStallScreen` (CRUD lapak khusus Admin dengan dialog konfirmasi + peringatan jika masih memiliki menu).
     9. `LoginScreen` (form tervalidasi `username`/`password` → `POST /login`, sesi disimpan di `SharedPreferences`).
   * **Persistence:** **REST API** (`fromJson`/`toJson`) sebagai satu-satunya penyimpanan permanen; tidak ada SQLite/cache lokal.
   * **State Management:** `Provider` (`AuthProvider`, `StallProvider`, `MenuProvider`, `CartProvider`, `TableProvider`) menangani `loading`, `empty`, `error`, dan `offline`.
   * **Sinkronisasi:** Semua operasi langsung ke REST API; `clientOrderId` (UUID) mencegah duplikasi pesanan saat *retry*. Tombol **Sync** / *pull-to-refresh* memuat ulang data.
   * **Pengayaan (Nilai Tambah):** Fitur **pencarian, filter lapak & kategori** + minimal 1 *unit test* (`flutter test`) lolos.
2. **Kualitas Kode & GitHub (Skor 4):**
   * Nama repo: `uas-mobile-<nim>-kantinku` (publik).
   * Minimal **10 commit** deskriptif tersebar di **>= 4 hari berbeda**.
   * `.gitignore` mengecualikan `build/`, file `.env`, dan kunci API REST.
   * `README.md` lengkap (termasuk langkah konfigurasi REST API dan sumber aset/paket) beserta minimal **5 screenshot** di folder `screenshots/`.
   * `flutter analyze` lolos tanpa *error*.
3. **Luaran Rilis & Akademik:**
   * APK release (`KantinKu_<NIM>_v1.0.0.apk`) diuji di HP Android sungguhan dan diunggah ke GitHub Releases (`v1.0.0`).
   * Laporan PDF (`Laporan_UAS_<NIM>_KantinKu.pdf`, 12-20 halaman): mencantumkan 3 peran pengguna beserta **akun uji** di Bab 2, **Use Case Diagram (`kantinku_usecase.png`)**, **ERD (`kantinku_erd_v2.png` dengan entitas `stalls`, `tables`, `users`)**, **Flowchart (`kantinku_flowchart_v2.png`)**, format JSON REST API, catatan ulasan *dummy* statis, serta catatan bagian yang dibantu AI.
   * Video penjelasan (8-12 menit, wajah tampil).

---

## 2. Fase Eksekusi (Least-to-Most DAG & Jadwal Commit >= 4 Hari)

### Hari 1 (12 Des 2026) — Phase 0: Setup Proyek, Endpoint REST API & Konfigurasi
* **Tugas:**
  * Buat proyek Flutter `kantinku` (Material 3) dan struktur folder (`models/`, `services/`, `repositories/`, `providers/`, `utils/`, `widgets/`, `screens/`, `test/`).
  * Siapkan endpoint **REST API** untuk `/stalls`, `/menus`, dan `/orders`.
  * Konfigurasi `.gitignore`, palet warna tema `ThemeData`, nama aplikasi **KantinKu**, ikon aplikasi kustom, dan aset gambar QRIS statis di `assets/images/`.
* **Target Commit (Hari 1):**
  1. `chore: inisialisasi proyek flutter kantinku dan struktur folder`
  2. `chore: konfigurasi endpoint rest api, tema warna, gitignore, aset qris, dan ikon`
* **Verification Gate:** `flutter analyze` nol *error*, proyek berhasil *build* awal.

### Hari 2 (13 Des 2026) — Phase 1: Domain Models & Pure Calculators
* **Tugas:**
  * Buat `Stall` (`id`, `name`, `location`, `isOpen`, `isSynced`).
  * Buat `MenuItem` (`stallId`, `fromMap`/`toMap`, `fromJson`/`toJson`, `rating`, `reviewCount`, `isAvailable`, `isSynced`).
  * Buat `CartItem` (termasuk `note` opsional) dan `OrderSummary` (termasuk `clientOrderId`, `paymentMethod`: `tunai`/`qris`, `paymentStatus`, `isSynced`).
  * Buat `PriceCalculator` di `utils/price_calculator.dart` (hitung subtotal, total item, format Rupiah).
  * Tulis *unit test* di `test/price_calculator_test.dart`, `test/stall_test.dart`, dan `test/menu_item_test.dart`.
* **Target Commit (Hari 2):**
  3. `feat: tambah model Stall, MenuItem, CartItem, dan OrderSummary`
  4. `feat: tambah kalkulator harga murni dan unit test model`
* **Verification Gate:** `flutter test` lulus 100%.

### Hari 3 (14 Des 2026) — Phase 2: Hybrid Persistence (REST API + SQLite)
* **Tugas:**
  * Repository langsung memanggil `RemoteApiService`; tidak ada `LocalDbService`.
  * Implementasi `RemoteApiService` (HTTP `GET`, `POST`, `PUT`, `DELETE` untuk `/stalls`, `/menus`, `/orders` dengan penanganan timeout & status kode).
  * Implementasi `MenuRepository` untuk mengatur alur *hybrid*: baca SQLite instan -> sinkron REST API -> *retry* item `isSynced = 0` saat Sync/pull-to-refresh/start -> *fallback* aman saat *offline*.
* **Target Commit (Hari 3):**
  5. `feat: implementasi layanan sqlite lokal untuk 4 tabel stalls, menus, orders, order_items`
  6. `feat: tambah layanan rest api dan repository hybrid offline-online dengan retry sync`
* **Verification Gate:** Tes simpan, ubah, hapus, dan *retry sync* saat *online* maupun *offline* tanpa *crash*.

### Hari 4 (15-16 Des 2026) — Phase 3: State Management (`Provider`)
* **Tugas:**
  * Implementasi `StallProvider` (daftar lapak, CRUD lapak, status `isOffline`, `loading`/`empty`/`error`).
  * Implementasi `MenuProvider` (state `loading`, `empty`, `error`, `isOffline`, pencarian teks, filter lapak `selectedStallId`, dan filter kategori).
  * Implementasi `CartProvider` (tambah/kurang/hapus item, catatan pembeli, metode pembayaran `tunai`/`qris`, `clientOrderId`, riwayat pesanan).
* **Target Commit (Hari 4):**
  7. `feat: tambah StallProvider dan MenuProvider dengan filter lapak, kategori, dan pencarian`
  8. `feat: tambah CartProvider dengan catatan, pembayaran tunai/qris, dan riwayat`
* **Verification Gate:** `flutter analyze` bersih, state lapak, filter, dan keranjang berubah akurat.

### Hari 5 (17-18 Des 2026) — Phase 4: Antarmuka UI (BottomNav 4 Tab & 8 Layar)
* **Tugas:**
  * Bangun `AppBottomNav` (4 tab tetap: **Menu, Keranjang, Riwayat, Profil**).
  * Bangun `CatalogScreen`, `MenuDetailScreen` (ulasan berlabel data contoh statis), `CartScreen` (QRIS statis + Tunai), `OrderSummaryScreen`, `OrderHistoryScreen`, dan `ProfileScreen`.
  * Bangun `ManageMenuScreen` dan `ManageStallScreen` (CRUD lengkap + form validasi + dialog konfirmasi hapus + cek relasi menu sebelum hapus lapak).
* **Target Commit (Hari 5):**
  9. `feat: bangun bottom nav 4 tab, katalog, detail menu, keranjang, ringkasan, dan riwayat`
  10. `feat: tambah profil, kelola menu crud, dan kelola lapak crud dengan validasi dan dialog hapus`
* **Verification Gate:** Seluruh alur navigasi, validasi form, status stok habis, *double-tap guard*, dan CRUD berjalan mulus di emulator/HP.

### Hari 6 (19-20 Des 2026) — Phase 5: Pengujian Final, Build APK Release, README & Laporan
* **Tugas:**
  * Jalankan `flutter analyze` dan `flutter test` final.
  * Lakukan *black-box testing* (skenario *online*, gagal jaringan, data kosong, stok habis, form kosong, hapus lapak/menu dengan konfirmasi, *double-tap checkout*, dua metode pembayaran, dan *retry sync*).
  * Atur versi di `pubspec.yaml` (`1.0.0+1`), jalankan `flutter build apk --release`, ganti nama menjadi `KantinKu_<NIM>_v1.0.0.apk`, lalu uji pasang di HP Android sungguhan.
  * Ambil minimal **5 screenshot** utama (disarankan 6-8 mencakup `ManageStallScreen` & `OrderHistoryScreen`), simpan ke `screenshots/`, lengkapi `README.md`, dan unggah APK ke GitHub Releases (`v1.0.0`).
  * Finalisasi `Laporan_UAS_<NIM>_KantinKu.pdf` (12-20 halaman) dan rekam video penjelasan (8-12 menit, wajah tampil).
* **Target Commit (Hari 6):**
  11. `docs: lengkapi readme, screenshot layar utama, dan catatan rilis v1.0.0`
* **Verification Gate:** Buka link GitHub, Releases APK, dan Video dari mode **Incognito** untuk memastikan semua dapat diakses publik sebelum tenggat **21 Desember 2026**.
