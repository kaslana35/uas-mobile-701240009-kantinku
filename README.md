# KantinKu

Aplikasi katalog menu kantin berbasis **Flutter 3.x / Dart 3.x (Material 3)** dengan arsitektur **REST API** dan state management **Provider**. Tidak memakai Firebase dan tidak memakai login.

**NIM:** 701240009 · **Repo:** `uas-mobile-701240009-kantinku`

## Status pengerjaan

| Fase | Tanggal | Status |
|---|---|---|
| 0 — Setup proyek, API mock, tema, aset | 12 Des 2026 | ✅ Selesai |
| 1 — Model & `PriceCalculator` + unit test | 13 Des 2026 | ✅ Selesai |
| 2 — SQLite, REST API, repository hybrid, `StallProvider`, `MenuProvider` & `CartProvider` | 14–20 Des 2026 | ✅ Selesai |
| 3 — 5 layar + bottom nav + CRUD menu & lapak | 15–17 Des 2026 | ✅ Selesai |
| 4 — Uji, APK release, README, laporan | 16 Des 2026 | ⏳ |

Kontrak kerangka terkunci di [`docs/SKELETON_LOCKED.md`](docs/SKELETON_LOCKED.md).

## Menjalankan aplikasi

```bash
flutter pub get
flutter run
```

Untuk build awal:

```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Menjalankan mock REST API

Backend memakai [`json-server`](https://github.com/typicode/json-server) lokal. Butuh Node.js ≥ 22.12.

```bash
cd mock-api
npm install
npm start
# API berjalan di http://localhost:3001
# Otomatis memasang adb reverse tcp:3001 tcp:3001 bila HP tersambung USB
```

Seed data ada di `mock-api/db.json` (5 menu: 3 Makanan, 1 Minuman, 1 Snack).

Terminal sekarang menampilkan **log setiap request**, misalnya:

```
[08.36.13] GET    /menus 200 17ms
[08.36.40] POST   /orders 201 5ms
[08.36.40] DELETE /orders/AGVhVQ-ODeY 200 3ms
```

Status hijau = 2xx, merah = 4xx/5xx. Ini memudahkan verifikasi bahwa aplikasi benar-benar menghubungi REST API.

### Base URL & konektivitas (LAN / USB)

Flutter membaca base URL dari environment variable **saat `flutter run`/build**.

Dukung **USB + Wi-Fi sekaligus** dengan `KANTINKU_API_BASE_URLS` (dipisah koma):

```bash
flutter clean
flutter run --release -d nvgeir459hucmz45 \
  --dart-define=KANTINKU_API_BASE_URLS=http://127.0.0.1:3001,http://192.168.1.10:3001
```

- `http://127.0.0.1:3001` → jalur USB (`npm start` otomatis memasang `adb reverse`)
- `http://192.168.1.10:3001` → jalur Wi-Fi LAN (cek IP PC dengan `ipconfig`)

Aplikasi mencoba kandidat berurutan; yang pertama sukses dipakai. Cabut kabel → kandidat USB gagal cepat, lalu Wi-Fi dipakai.

Kompatibilitas lama tetap ada:

```bash
# Satu alamat saja
flutter run --dart-define=KANTINKU_API_BASE_URL=http://10.0.2.2:3001
```

Tanpa `--dart-define`, aplikasi mencoba otomatis:

```
http://127.0.0.1:3001  →  http://localhost:3001  →  http://10.0.2.2:3001
```

Timeout 3 detik per alamat; alamat yang berhasil dipakai tercatat di `RemoteApiService.activeBaseUrl`. Jadi **LAN dan USB bisa dipakai bergantian tanpa rebuild**, selama kedua alamat dimasukkan di `KANTINKU_API_BASE_URLS`. Kalau IP PC berubah karena DHCP, ubah angka IP di perintah lalu build ulang.

Setelah firewall dibuka, URL LAN bekerja **baik dengan kabel USB terpasang maupun tidak**. `adb reverse` dipakai sebagai cadangan bila Wi-Fi tidak tersedia.

#### Izin firewall Windows (sekali, PowerShell Administrator)

```powershell
Set-NetConnectionProfile -Name "Bayu" -NetworkCategory Private
netsh advfirewall set allprofiles firewallpolicy blockinbound,allowoutbound
New-NetFirewallRule -DisplayName "KantinKu Mock API 3001" -Direction Inbound -Protocol TCP -LocalPort 3001 -Action Allow -Profile Any
```

> Penting: `BlockInboundAlways` menolak semua koneksi masuk meskipun aturan `Allow` sudah ada. Pastikan berubah menjadi `BlockInbound,AllowOutbound`.

Verifikasi dari HP:

```bash
adb shell "nc -z -w 2 192.168.1.6 3001 && echo OPEN"
```

Default bila `--dart-define` tidak di-set: `http://10.0.2.2:3001` (khusus emulator). Koneksi gagal tidak membuat aplikasi crash — data tetap dibaca dari cache SQLite dan banner **Mode Offline (Cache)** ditampilkan.

Catatan: `json-server` v1 beta tidak menyediakan log per-request lewat CLI, jadi `mock-api/server.js` membungkus handler-nya untuk mencetak log. Cukup lihat terminal tempat `npm start` dijalankan — atau cek perubahan `mock-api/db.json` setelah memesan.

## Endpoint

| Method | Endpoint | Fungsi |
|---|---|---|
| `GET` | `/menus` | Sync daftar menu |
| `POST` | `/menus` | Tambah menu |
| `PUT` | `/menus/:id` | Ubah menu |
| `DELETE` | `/menus/:id` | Hapus menu |
| `POST` | `/orders` | Kirim pesanan beserta `items[]` |

## Struktur folder

```
lib/
  main.dart              entry point + route table
  theme/                 palet terracotta–cream
  models/                MenuItem, CartItem, OrderSummary
  utils/                 PriceCalculator (Dart murni)
  services/              RemoteApiService
  repositories/          MenuRepository (hybrid fallback)
  providers/             StallProvider, MenuProvider, CartProvider
  widgets/               AppBottomNav dan komponen reusable
  screens/               6 halaman
mock-api/                json-server + db.json
assets/images/           foto menu & QRIS statis
docs/                    kontrak & artefak perencanaan
screenshots/             bukti 5 layar utama (Hari 5)
```

## Screenshot

| Katalog (online) | Katalog (filter lapak) | Keranjang |
|---|---|---|
| ![Katalog](screenshots/01_katalog_online.png) | ![Filter lapak](screenshots/05_katalog_lapak.png) | ![Keranjang](screenshots/03_keranjang.png) |

| Mode offline | Katalog tersinkron |
|---|---|
| ![Offline](screenshots/04_mode_offline.png) | ![Sinkron](screenshots/02_katalog_tersinkron.png) |

## Laporan

Laporan PDF: [`Laporan_UAS_701240009_KantinKu.pdf`](Laporan_UAS_701240009_KantinKu.pdf) — 16 halaman, A4, Times New Roman 12 pt, spasi 1,5.

## Catatan

- Dua peran: **Mode Pembeli (Mahasiswa)** dan **Mode Pengelola (Admin)**, tanpa login. Navigasi utama memakai bottom nav (Menu, Keranjang, Riwayat, Profil); mode pengelola diakses dari halaman Profil (**Kelola Menu** & **Kelola Lapak**).
- Setiap menu dimiliki satu lapak; katalog bisa difilter per lapak. Seed 3 lapak di `mock-api/db.json`.
- Saat checkout, pembeli memilih **meja kosong**; meja yang dipilih ditandai terisi dan nomornya muncul di struk. Seed 6 meja di `mock-api/db.json` (`/tables`).
- Pembayaran hanya `tunai` (Bayar di Kantin) atau `qris` (QRIS / E-Wallet Simulasi).
- Semua ilustrasi menu disimpan sebagai aset aplikasi di `assets/images/` (8 gambar, hasil generasi Gemini, di-resize ke 800×800). QRIS statis juga dibuat lokal.
- Sumber paket: `provider`, `sqflite`, `http`, `path`, `synchronized`, `uuid`, `material_ui`, `chokidar`, `lowdb`, `json-server` — dicantumkan di `pubspec.yaml` / `mock-api/package.json`.
