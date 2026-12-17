# `plan.md` — Peta Jalan Eksekusi Proyek **KantinKu** (v5 — REST API + SQLite)

Dokumen ini disusun menggunakan pendekatan **Backcasting ($S_T \to S_0$)**—mengunci target akhir rilis v1.0 dan seluruh syarat penilaian **UAS Pemrograman Mobile SI 5** (batas pengumpulan **21 Desember 2026**), lalu menarik mundur tahapan eksekusi hingga *setup* hari pertama dengan arsitektur **REST API + SQLite** (tanpa Firebase) serta pemisahan peran **Mahasiswa (Pembeli)** dan **Pengelola Kantin (Admin)**.

---

## 1. Target Akhir ($S_T$ — Definisi Selesai v1.0)

Aplikasi **KantinKu** dinyatakan siap kumpul apabila memenuhi seluruh poin berikut:
1. **Fungsionalitas Lengkap (Skor 4):**
   * **5 Layar Utama** terhubung navigasi (`Drawer` dengan pemisah **Mode Pembeli** & **Mode Pengelola**) dan pengiriman data antarhalaman:
     1. `CatalogScreen` (Beranda: status Online/Offline, pencarian, filter kategori, daftar menu, tombol *Sync*).
     2. `MenuDetailScreen` (Foto, kategori, badge Tersedia/Habis, rating & cuplikan ulasan *read-only*, deskripsi, input catatan pembeli opsional, *sticky bottom bar* dengan pengatur jumlah `- / +` serta pratinjau subtotal langsung).
     3. `CartScreen` (Daftar keranjang & catatan item, input nama pemesan opsional, pilih metode pembayaran **Bayar di Kantin (Tunai)** atau **QRIS / E-Wallet Simulasi**, buat pesanan).
     4. `OrderSummaryScreen` (Struk digital, status pembayaran, status simpan lokal/tersinkron REST API).
     5. `ManageMenuScreen` (CRUD lengkap khusus Pengelola Kantin: tambah, ubah, hapus menu dengan dialog konfirmasi + form validasi).
   * **Hybrid Persistence:** **REST API** sebagai backend utama *online* (`fromJson`/`toJson`) + **SQLite** sebagai *cache* lokal (*offline-first*, `fromMap`/`toMap`).
   * **State Management:** `Provider` (`MenuProvider` dan `CartProvider`) menangani `loading`, `empty`, `error`, dan `offline`.
   * **Pengayaan (Nilai Tambah):** Fitur **pencarian & filter kategori** + minimal 1 *unit test* (`flutter test`) lolos.
2. **Kualitas Kode & GitHub (Skor 4):**
   * Nama repo: `uas-mobile-<nim>-kantinku` (publik).
   * Minimal **10 commit** deskriptif tersebar di **≥ 4 hari berbeda**.
   * `.gitignore` mengecualikan `build/`, file `.env`, dan kunci API REST.
   * `README.md` lengkap (termasuk langkah konfigurasi REST API dan sumber aset/paket) beserta minimal **5 screenshot** di folder `screenshots/`.
   * `flutter analyze` lolos tanpa *error*.
3. **Luaran Rilis & Akademik:**
   * APK release (`KantinKu_<NIM>_v1.0.0.apk`) diuji di HP Android sungguhan dan diunggah ke GitHub Releases (`v1.0.0`).
   * Laporan PDF (`Laporan_UAS_<NIM>_KantinKu.pdf`, 12–20 halaman): mencantumkan 2 peran pengguna di Bab 2, **Use Case Diagram (`kantinku_usecase.png`)**, **ERD (`kantinku_erd_v2.png`)**, **Flowchart (`kantinku_flowchart_v2.png`)**, struktur tabel SQLite, format JSON REST API, serta catatan bagian yang dibantu AI. *(Tidak memerlukan akun uji karena tidak memakai fitur login).*
   * Video penjelasan (8–12 menit, wajah tampil).

---

## 2. Fase Eksekusi (Least-to-Most DAG & Jadwal Commit ≥ 4 Hari)

> **Catatan:** Tanggal di bawah disesuaikan mulai **12 Desember 2026** agar memenuhi syarat minimal 4 hari berbeda sebelum tenggat **21 Desember 2026**.

### Hari 1 (12 Des 2026) — Phase 0: Setup Proyek, Endpoint REST API & Konfigurasi
* **Tugas:**
  * Buat proyek Flutter `kantinku` (Material 3) dan struktur folder (`models/`, `services/`, `repositories/`, `providers/`, `utils/`, `widgets/`, `screens/`, `test/`).
  * Siapkan endpoint **REST API** untuk menu & pesanan (serta simpan URL/kunci API di konfigurasi terpisah yang aman).
  * Konfigurasi `.gitignore` (kecualikan `build/` dan kunci API), terapkan palet warna tema di `ThemeData`, ganti nama aplikasi menjadi **KantinKu**, serta siapkan ikon aplikasi kustom & aset gambar QRIS statis di `assets/images/`.
* **Target Commit (Hari 1):**
  1. `chore: inisialisasi proyek flutter kantinku dan struktur folder`
  2. `chore: konfigurasi endpoint rest api, tema warna, gitignore, aset qris, dan ikon`
* **Verification Gate:** `flutter analyze` nol *error*, proyek berhasil *build* awal.

### Hari 2 (13 Des 2026) — Phase 1: Domain Models & Pure Calculators
* **Tugas:**
  * Buat `MenuItem` (`fromMap`/`toMap` untuk SQLite, `fromJson`/`toJson` untuk REST API, `rating`, `reviewCount`, `isAvailable`, `isSynced`).
  * Buat `CartItem` (termasuk `note` opsional) dan `OrderSummary` (termasuk `paymentMethod`: `tunai`/`qris` dan `paymentStatus`).
  * Buat `PriceCalculator` di `utils/price_calculator.dart` (hitung subtotal, total item, format Rupiah).
  * Tulis *unit test* di `test/price_calculator_test.dart` dan `test/menu_item_test.dart` (uji konversi `fromMap`/`toMap` dan `fromJson`/`toJson`).
* **Target Commit (Hari 2):**
  3. `feat: tambah model MenuItem, CartItem, dan OrderSummary`
  4. `feat: tambah kalkulator harga murni dan unit test`
* **Verification Gate:** `flutter test` lulus 100%.

### Hari 3 (14 Des 2026) — Phase 2: Hybrid Persistence (REST API + SQLite)
* **Tugas:**
  * Implementasi `LocalDbService` (SQLite tabel `menus`, `orders`, dan `order_items` termasuk kolom `rating`, `review_count`, dan `note`).
  * Implementasi `RemoteApiService` (HTTP `GET`, `POST`, `PUT`, `DELETE` ke REST API dengan penanganan timeout & status kode).
  * Implementasi `MenuRepository` untuk mengatur alur *hybrid*: baca SQLite instan -> sinkron REST API di latar belakang -> *fallback* aman saat *offline*.
* **Target Commit (Hari 3):**
  5. `feat: implementasi layanan sqlite lokal untuk cache menu dan pesanan`
  6. `feat: tambah layanan rest api dan repository hybrid offline-online`
* **Verification Gate:** Tes simpan, ubah, dan hapus data saat mode *online* maupun *offline* (tanpa *crash*).

### Hari 4 (15–16 Des 2026) — Phase 3: State Management (`Provider`)
* **Tugas:**
  * Implementasi `MenuProvider` (mengelola state `loading`, `empty`, `error`, `isOffline`, pencarian teks, dan filter kategori *Semua/Makanan/Minuman/Snack*).
  * Implementasi `CartProvider` (tambah/kurang/hapus item, simpan catatan pembeli, pilih metode pembayaran `Tunai` atau `QRIS Simulasi`, buat `OrderSummary`).
* **Target Commit (Hari 4):**
  7. `feat: tambah MenuProvider dengan filter kategori, pencarian, dan status offline`
  8. `feat: tambah CartProvider dengan catatan, pembayaran tunai dan qris simulasi`
* **Verification Gate:** `flutter analyze` bersih, state keranjang dan filter berubah akurat.

### Hari 5 (17–18 Des 2026) — Phase 4: Antarmuka UI (5 Layar + Drawer) & CRUD
* **Tugas:**
  * Bangun `AppBottomNav` (Menu, Keranjang, Riwayat, Profil) + `ProfileScreen` sebagai pintu **Kelola Menu** dan **Kelola Lapak**; tambah `ManageStallScreen` (CRUD lapak) dan filter katalog per lapak.
  * Bangun `CatalogScreen` (banner Online/Offline + tombol Sync, search bar, filter chip, grid kartu menu, penanganan *loading/empty/error*).
  * Bangun `MenuDetailScreen` (foto hero, status Tersedia/Habis, rating & ulasan ringkas *read-only*, deskripsi, input catatan pembeli, dan *sticky bottom bar* pengatur jumlah + pratinjau subtotal; tombol nonaktif saat stok habis).
  * Bangun `CartScreen` (daftar item beserta catatan, pilihan metode pembayaran **Bayar di Kantin (Tunai)** & **QRIS / E-Wallet Simulasi** beserta tampilan QR statis + tombol konfirmasi bayar).
  * Bangun `OrderSummaryScreen` (struk digital lengkap dengan status pembayaran dan status sinkronisasi lokal/REST API).
  * Bangun `ManageMenuScreen` (daftar menu, form tambah/ubah tervalidasi, dan dialog konfirmasi sebelum hapus).
* **Target Commit (Hari 5):**
  9. `feat: bangun drawer dua peran, layar katalog, detail menu, keranjang, dan ringkasan`
  10. `feat: tambah halaman kelola menu crud dengan validasi form dan dialog hapus`
* **Verification Gate:** Seluruh alur navigasi, validasi form, status stok habis, dan CRUD berjalan mulus di emulator/HP.

### Hari 6 (19–20 Des 2026) — Phase 5: Pengujian, Build APK Release, README & Laporan
* **Tugas:**
  * Jalankan `flutter analyze` dan `flutter test` final.
  * Lakukan *black-box testing* (skenario *online*, *offline*, stok habis, form kosong, hapus dengan konfirmasi, dua metode pembayaran).
  * Atur versi di `pubspec.yaml` (`1.0.0+1`), jalankan `flutter build apk --release`, ganti nama menjadi `KantinKu_<NIM>_v1.0.0.apk`, lalu uji pasang di HP Android sungguhan.
  * Ambil minimal **5 screenshot** utama (`CatalogScreen`, `MenuDetailScreen`, `CartScreen`, `OrderSummaryScreen`, `ManageMenuScreen`), simpan ke `screenshots/`, lengkapi `README.md` (langkah konfigurasi REST API), dan unggah APK ke GitHub Releases (`v1.0.0`).
  * Finalisasi `Laporan_UAS_<NIM>_KantinKu.pdf` (12–20 halaman, sertakan Use Case Diagram, ERD, Flowchart, struktur tabel SQLite, format JSON API, dan catatan pemakaian AI) serta rekam video penjelasan (8–12 menit, wajah tampil).
* **Target Commit (Hari 6):**
  11. `docs: lengkapi readme, screenshot 5 layar utama, dan catatan rilis v1.0.0`
* **Verification Gate:** Buka link GitHub, Releases APK, dan Video dari mode **Incognito** untuk memastikan semua dapat diakses publik sebelum dikumpulkan pada **21 Desember 2026**.
