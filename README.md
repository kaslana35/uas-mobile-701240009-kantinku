# KantinKu

Aplikasi katalog menu kantin **self-order** berbasis **Flutter 3.x / Dart 3.x (Material 3)** dengan arsitektur **REST-only** ke backend **Node.js + Express + SQLite**, state management **Provider**, dan web panel untuk **Admin Kantin** serta **Pemilik Lapak**. Tidak memakai Firebase.

**NIM:** 701240009 · **Repo:** `https://github.com/kaslana35/uas-mobile-701240009-kantinku.git`

**Rilis v1.0.0:** [`KantinKu_701240009_v1.0.0.apk`](https://github.com/kaslana35/uas-mobile-701240009-kantinku/releases/download/v1.0.0/KantinKu_701240009_v1.0.0.apk) · [Halaman Release](https://github.com/kaslana35/uas-mobile-701240009-kantinku/releases/tag/v1.0.0)

## Status pengerjaan

| Fase | Tanggal | Status |
|---|---|---|
| 0 — Setup proyek, tema, aset | 12 Des 2026 | ✅ |
| 1 — Model & `PriceCalculator` + unit test | 13 Des 2026 | ✅ |
| 2 — REST API, repository, Provider, multi-URL fallback | 14–20 Des 2026 | ✅ |
| 3 — Bottom nav 3 tab, checkout, meja, status pesanan | 15–23 Des 2026 | ✅ |
| 4 — Backend Express + SQLite, login/register, hashing, web panel | 23–24 Des 2026 | ✅ |
| 5 — APK release, GitHub Releases, README & laporan PDF | 24 Des 2026 | ✅ |
| 6 — Screenshot terbaru, video demo, verifikasi link | menyusul | ⏳ |

Kontrak teknis terkunci di [`docs/SKELETON_LOCKED.md`](docs/SKELETON_LOCKED.md).

## Arsitektur singkat

```
Flutter (3 tab: Menu, Keranjang, Riwayat)  --REST-->  Express + SQLite (kantin_backend/)
Mahasiswa: tanpa login, langsung pesan                 Web panel (/): login Admin & Pemilik Lapak
```

- **Mahasiswa** memakai aplikasi Flutter tanpa login: lihat katalog, filter lapak/kategori, pilih meja kosong, pilih pembayaran (`tunai` / `qris`), isi **Permintaan untuk pemilik (opsional)**, checkout, lihat status di Riwayat, dan tekan **Selesai Makan** bila selesai.
- **Admin Kantin / Pemilik Lapak** mengelola lewat **web panel** di `http://localhost:3001/`: login/daftar, pendapatan, pesanan (ubah status & tandai lunas tunai), CRUD menu + upload foto, kelola meja, dan CRUD lapak.
- **Penyimpanan permanen** ada di SQLite (`kantin_backend/db.sqlite`). Tidak ada cache offline; bila koneksi gagal tampil error + **Coba Lagi**.
- Riwayat di app difilter ke pesanan yang dibuat dari perangkat itu (`clientOrderId` disimpan lokal), sehingga mahasiswa tidak melihat pesanan orang lain.

## Panduan menjalankan (untuk dosen / penguji)

**Prasyarat (versi yang diuji):**
- **Node.js ≥ 22.5** (backend memakai `node:sqlite`; diuji di `v26.13.1`). Node 18/20 akan gagal membuka modul `node:sqlite`.
- **Flutter 3.50.2 / Dart 3.14.2** (material channel stable).
- HP Android terhubung lewat **USB** atau **satu Wi-Fi** dengan PC penguji.

**Langkah 1 — Jalankan backend + web panel:**

```bash
cd kantin_backend
npm install
npm start
# API + web panel: http://localhost:3001/
```

Seed otomatis dimuat ke `db.sqlite` saat pertama jalan: **3 lapak**, **8 menu**, **6 meja**, **3 akun uji**, dan contoh pesanan (termasuk satu dengan permintaan `less sugar`). Foto upload tersimpan di `kantin_backend/uploads/`.

> **Jalur USB:** `npm start` otomatis menjalankan `adb reverse tcp:3001 tcp:3001` bila `adb` tersedia di `PATH`. Jika `adb` tidak di `PATH`, set variabel lingkungan `ADB_PATH` ke berkas `adb.exe` (mis. `C:\Users\<user>\AppData\Local\Android\Sdk\platform-tools\adb.exe`) sebelum `npm start`. Alternatif tanpa USB: gunakan jalur Wi-Fi LAN pada Langkah 2.

**Langkah 2 — Jalankan aplikasi Flutter (dari source):**

```bash
cd ..
flutter pub get
flutter run --dart-define=KANTINKU_API_BASE_URLS=http://127.0.0.1:3001,http://<IP-PC-PENGUJI>:3001
```

Cek IP PC dengan `ipconfig` dan ganti `<IP-PC-PENGUJI>`. `127.0.0.1` dipakai lewat USB (`adb reverse`), IP LAN dipakai lewat Wi-Fi. **Jangan menjalankan `flutter run` tanpa `--dart-define`** pada HP fisik, karena fallback `10.0.2.2` hanya untuk emulator.

**Langkah 3 — Coba alur utama:**

1. Buka `http://localhost:3001/` di browser, login `admin` / `admin123` (panel Pendapatan, Pesanan, Menu, Meja, Lapak).
2. Buka aplikasi di HP sebagai **Mahasiswa tanpa login**, pilih menu, isi **Permintaan untuk pemilik (opsional)**, tambah ke Keranjang.
3. Pilih **meja kosong** + metode bayar (`tunai`/`qris`), tekan **Buat Pesanan**, lihat status di tab Riwayat.
4. Kembali ke panel: lihat pesanan beserta permintaannya, ubah status (`Diproses` / `Siap Diambil` / `Selesai`) atau **Tandai Lunas** untuk tunai; cek Pendapatan.
5. Di aplikasi, tekan **Selesai Makan** bila selesai (atau tunggu auto-selesai 45 menit) → meja kembali kosong.

Verifikasi tambahan:

```bash
flutter analyze
flutter test
```

> **Penting tentang APK di Releases:** `KantinKu_701240009_v1.0.0.apk` di-build dengan kandidat URL `https://thick-education-vessel-prerequisite.trycloudflare.com`, `http://127.0.0.1:3001`, dan `http://192.168.1.9:3001` (IP komputer penulis). APK itu **tidak akan tersambung** jika hanya menjalankan `npm start` di komputer lain tanpa tunnel/URL tersebut. Untuk pengujian di PC lain, gunakan Langkah 2, atau build ulang APK:
>
> ```bash
> flutter build apk --release \
>   --dart-define=KANTINKU_API_BASE_URLS=http://127.0.0.1:3001,http://<IP-PC-PENGUJI>:3001
> ```

### Akun uji & registrasi

| Peran | Username | Password | Wewenang (web panel) |
|---|---|---|---|
| Admin Kantin | `admin` | `admin123` | Semua menu, lapak, meja, pesanan, pendapatan |
| Pemilik Lapak Bu Sari | `bu_sari` | `lapak123` | Menu, status pesanan, pendapatan hanya `S-001` |
| Pemilik Lapak Pak Budi | `pak_budi` | `lapak123` | Menu, status pesanan, pendapatan hanya `S-002` |

Tombol **Daftar** di halaman login panel membuat akun **Pemilik Lapak** baru + lapak baru otomatis (`POST /register`), lalu langsung masuk. Password disimpan sebagai hash `scrypt` + salt per user; token Bearer di memori server berlaku 24 jam.

### Base URL, LAN, USB, dan Cloudflare Tunnel

Flutter membaca base URL saat `flutter run`/`build` lewat `KANTINKU_API_BASE_URLS` (dipisah koma, dicoba berurutan):

```bash
flutter clean
flutter run --release -d <device-id> \
  --dart-define=KANTINKU_API_BASE_URLS=http://127.0.0.1:3001,http://192.168.1.9:3001
```

- `http://127.0.0.1:3001` → USB (`npm start` memasang `adb reverse`)
- `http://192.168.1.9:3001` → Wi-Fi LAN (cek IP PC dengan `ipconfig`)
- Tanpa `--dart-define`, mencoba `127.0.0.1`, `localhost`, dan `10.0.2.2`.

Untuk akses dari luar jaringan saat demo, pasang `cloudflared` lalu jalankan quick tunnel setelah `npm start`:

```cmd
cloudflared tunnel --url http://localhost:3001
```

Lalu build ulang APK dengan URL tunnel yang muncul sebagai kandidat pertama. URL quick tunnel berubah setiap dijalankan (opsional, tidak wajib untuk uji di satu jaringan).

#### Izin firewall Windows (sekali, PowerShell Administrator)

```powershell
New-NetFirewallRule -DisplayName "KantinKu Backend 3001" -Direction Inbound -Protocol TCP -LocalPort 3001 -Action Allow -Profile Any
```

## Endpoint

| Method | Endpoint | Otorisasi | Fungsi |
|---|---|---|---|
| `POST` | `/login` | Publik | Verifikasi `username`/`password` (`scrypt`) → `{token, username, role, displayName, stallId}` |
| `POST` | `/register` | Publik | Daftar Pemilik Lapak + buat lapak baru otomatis → token |
| `GET` | `/stalls`, `/menus`, `/orders`, `/tables` | Publik | Baca data |
| `GET` | `/reports/revenue` | Admin / Pemilik Lapak | Pendapatan lunas/belum lunas per lapak dari item order non-batal |
| `POST` | `/orders` | Publik (Mahasiswa) | Kirim pesanan + `items[]` (termasuk `note` permintaan) + `clientOrderId` anti-duplikat |
| `POST` | `/orders/:id/finish` | Publik (`clientOrderId` cocok) | Tandai pesanan selesai + bebaskan meja |
| `PUT`/`PATCH` | `/orders/:id` | Admin / Pemilik Lapak | Update `orderStatus` (`Diterima/Diproses/Siap Diambil/Selesai/Dibatalkan`) atau `paymentStatus` |
| `POST` | `/upload` | Bearer token | Upload foto menu (PNG/JPG/WEBP, maks 5 MB) → `{url}` |
| `POST`/`PUT`/`DELETE` | `/menus` | Bearer token | Admin: semua menu; Pemilik Lapak: hanya `stallId` miliknya |
| `POST`/`PUT`/`DELETE` | `/stalls` | Bearer token | Admin: semua lapak; Pemilik Lapak: hanya `PUT` profil lapaknya |
| `PUT`/`PATCH` | `/tables/:id` | Publik (`isOccupied` saja) / Admin (semua field) | Tandai meja kosong/terisi saat checkout, kelola penuh oleh admin |

Respons `401` bila tanpa token atau sesi berakhir, `403` bila di luar wewenang, `400` untuk validasi input.

## Alur status pesanan

`Diterima` → `Diproses` → `Siap Diambil` → `Selesai` (atau `Dibatalkan`).

- Pesanan baru otomatis `Diterima`; `paymentStatus` = `Menunggu Pembayaran di Kantin` (tunai) atau `Lunas (QRIS)`.
- Admin/Pemilik Lapak mengubah status & menandai lunas tunai lewat web panel; Pemilik Lapak hanya untuk pesanan yang memuat menu lapaknya.
- Mahasiswa melihat status di Riwayat dan dapat menekan **Selesai Makan** untuk menyelesaikan lebih awal.
- Pesanan aktif yang lewat **45 menit** otomatis jadi `Selesai` dan meja dibebaskan saat data order diakses.
- Field **Permintaan untuk pemilik** (`note` per item) tidak mengubah harga/status, hanya diteruskan ke panel sebagai `Permintaan: <isi>`.

## Struktur folder

```
lib/
  main.dart              entry point + MultiProvider + 5 route
  theme/                 palet terracotta–cream
  models/                AuthUser, MenuItem, Stall, CartItem, OrderSummary, DiningTable
  utils/                 PriceCalculator (Dart murni)
  services/              RemoteApiService (REST + multi-URL + auth header + upload)
  repositories/          MenuRepository (REST-only)
  providers/             AuthProvider, StallProvider, MenuProvider, CartProvider, TableProvider
  widgets/               AppBottomNav, MenuCard, MenuImage, StatusBanner, EmptyState, QrisPanel
  screens/               MainShell, CatalogScreen, MenuDetailScreen, CartScreen,
                         OrderSummaryScreen, OrderHistoryScreen (+ layar lama tak ter-route)
kantin_backend/          Express + node:sqlite + multer + CORS
  server.js, seed.json, package.json
  public/                web panel: index.html, css/, js/, features/* (per fitur)
assets/images/           ilustrasi menu + qris.png
docs/                    kontrak & artefak perencanaan
screenshots/             bukti layar utama
KantinKu_701240009_v1.0.0.apk   APK release (diunggah ke GitHub Releases v1.0.0)
```

## Screenshot

| Katalog | Filter lapak | Keranjang |
|---|---|---|
| ![Katalog](screenshots/01_katalog_online.png) | ![Filter lapak](screenshots/05_katalog_lapak.png) | ![Keranjang](screenshots/03_keranjang.png) |

| Ringkasan pesanan | Riwayat pesanan |
|---|---|
| ![Ringkasan](screenshots/02_katalog_tersinkron.png) | ![Riwayat](screenshots/04_mode_offline.png) |

## Laporan

Laporan PDF: [`Laporan_UAS_701240009_KantinKu.pdf`](Laporan_UAS_701240009_KantinKu.pdf) — A4, Times New Roman 12 pt, spasi 1,5.

## Catatan

- Tiga peran: **Mahasiswa** (publik, self-order di app Flutter), **Pemilik Lapak** (login web panel, terikat `stallId`), **Admin Kantin** (login web panel, akses penuh). Navigasi app memakai bottom nav 3 tab (Menu, Keranjang, Riwayat); pengelolaan ada di web panel.
- Satu menu dimiliki satu lapak; katalog dapat difilter per lapak dan kategori. Saat checkout wajib memilih **meja kosong**.
- Pembayaran closed-world: `tunai` atau `qris` (simulasi). Ulasan hanya 2 cuplikan statis berlabel "Data contoh (statis)".
- Semua ilustrasi menu bawaan disimpan di `assets/images/`; foto custom dari HP/Galeri diunggah ke `/upload` dan disimpan sebagai URL.
- Paket Flutter: `provider`, `http`, `uuid`, `shared_preferences`, `image_picker`, `material_ui`. Paket backend: `express`, `cors`, `multer`, `node:sqlite` (bawaan Node).
