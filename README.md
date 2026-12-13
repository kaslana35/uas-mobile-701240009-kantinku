# KantinKu

Aplikasi katalog menu kantin berbasis **Flutter 3.x / Dart 3.x (Material 3)** dengan arsitektur **hybrid REST API + SQLite** dan state management **Provider**. Tidak memakai Firebase dan tidak memakai login.

**NIM:** 701240009 · **Repo:** `uas-mobile-701240009-kantinku`

## Status pengerjaan

| Fase | Tanggal | Status |
|---|---|---|
| 0 — Setup proyek, API mock, tema, aset | 12 Des 2026 | ✅ Selesai |
| 1 — Model & `PriceCalculator` + unit test | 13 Des 2026 | ✅ Selesai |
| 2 — SQLite, REST API, repository hybrid | 14 Des 2026 | ✅ Selesai |
| 3 — `MenuProvider` & `CartProvider` | 15–16 Des 2026 | ✅ Selesai |
| 4 — 5 layar + Drawer + CRUD | 17–18 Des 2026 | ⏳ |
| 5 — Uji, APK release, README, laporan | 19–20 Des 2026 | ⏳ |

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
```

Seed data ada di `mock-api/db.json` (5 menu: 3 Makanan, 1 Minuman, 1 Snack).

### Base URL

Flutter membaca base URL dari environment variable:

```bash
# Emulator Android
flutter run --dart-define=KANTINKU_API_BASE_URL=http://10.0.2.2:3001

# HP Android sungguhan (ganti IP dengan IP PC yang menjalankan json-server)
flutter run --dart-define=KANTINKU_API_BASE_URL=http://192.168.1.5:3001

# Flutter web / desktop
flutter run --dart-define=KANTINKU_API_BASE_URL=http://localhost:3001
```

Default bila tidak di-set: `http://10.0.2.2:3001`. Koneksi gagal tidak membuat aplikasi crash — data tetap dibaca dari cache SQLite dan banner **Mode Offline (Cache)** ditampilkan.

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
  services/              LocalDbService, RemoteApiService
  repositories/          MenuRepository (hybrid fallback)
  providers/             MenuProvider, CartProvider
  widgets/               AppDrawer dan komponen reusable
  screens/               6 halaman
mock-api/                json-server + db.json
assets/images/           foto menu & QRIS statis
docs/                    kontrak & artefak perencanaan
screenshots/             bukti 5 layar utama (Hari 5)
```

## Catatan

- Dua peran: **Mode Pembeli (Mahasiswa)** dan **Mode Pengelola (Admin)** dipisahkan oleh `Divider` di Drawer, tanpa login.
- Pembayaran hanya `tunai` (Bayar di Kantin) atau `qris` (QRIS / E-Wallet Simulasi).
- Semua foto menu disimpan lokal di `assets/images/` agar tetap tampil saat offline.
