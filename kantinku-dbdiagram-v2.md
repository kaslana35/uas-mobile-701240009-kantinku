# Skema REST API — **KantinKu** (v7 — REST-only + Login)

Aplikasi **tidak memakai SQLite**. Penyimpanan permanen berada di mock REST API (`json-server`) dengan lima koleksi: `stalls`, `menus`, `orders`, `tables`, dan `users`. Format ini dipakai untuk Bab 3 laporan sebagai pengganti struktur tabel SQLite.

```json
GET /stalls
[
  {
    "id": "S-001",
    "name": "Lapak Bu Sari",
    "ownerName": "Bu Sari",
    "location": "Kantin Utama - Lapak 1",
    "isAvailable": 1,
    "isSynced": 1,
    "updatedAt": "2026-12-20T08:00:00Z"
  }
]

GET /menus
[
  {
    "id": "M-001",
    "name": "Nasi Goreng Spesial",
    "category": "Makanan",
    "stallId": "S-001",
    "price": 15000,
    "description": "Nasi goreng khas Indonesia.",
    "imageUrl": "assets/images/nasi_goreng.png",
    "rating": 4.8,
    "reviewCount": 24,
    "reviewPreview1": "Porsinya besar.",
    "reviewPreview2": "Pedasnya pas.",
    "isAvailable": 1,
    "isSynced": 1,
    "updatedAt": "2026-12-20T08:00:00Z"
  }
]

POST /orders
{
  "id": "ORD-20261220-001",
  "clientOrderId": "uuid-dari-perangkat",
  "tableId": "T-03",
  "customerName": "Budi",
  "totalItems": 2,
  "totalPrice": 20000,
  "paymentMethod": "qris",
  "paymentStatus": "Lunas (QRIS)",
  "isSynced": 1,
  "createdAt": "2026-12-20T09:00:00Z",
  "items": [
    {
      "menu": { "...": "snapshot MenuItem" },
      "quantity": 1,
      "subtotal": 15000,
      "note": "Tidak pedas"
    }
  ]
}
```

GET /tables
[
  { "id": "T-01", "number": "Meja 1", "capacity": 2, "isOccupied": true }
]

POST /login
{ "username": "bu_sari", "password": "lapak123" }
→ 200 { "token": "uuid", "role": "pemilik_lapak", "displayName": "Bu Sari", "stallId": "S-001" }
→ 401 { "error": "Username atau password salah" }

GET /users   (seeding akun uji)
[
  { "id": "U-001", "username": "admin", "password": "admin123",
    "role": "admin", "displayName": "Admin Kantin", "stallId": null },
  { "id": "U-002", "username": "bu_sari", "password": "lapak123",
    "role": "pemilik_lapak", "displayName": "Bu Sari", "stallId": "S-001" }
]
```

## Relasi antar-koleksi

| Relasi | Kardinalitas | Keterangan |
|---|---|---|
| `stalls` → `menus` | 1 : N | `menus.stallId` merujuk `stalls.id` |
| `stalls` → `users` | 1 : 0..N | `users.stallId` merujuk `stalls.id` untuk Pemilik Lapak |
| `tables` → `orders` | 1 : N | `orders.tableId` merujuk `tables.id` |
| `orders` → `items[]` | 1 : N | item disimpan sebagai snapshot di dalam order |
| `menus` → `items[]` | 1 : N | `menu` disimpan sebagai snapshot saat pemesanan |

## Endpoint & Otorisasi

| Method | Endpoint | Otorisasi | Fungsi |
|---|---|---|---|
| `GET` | `/stalls`, `/menus`, `/orders`, `/tables` | Publik | Ambil daftar |
| `POST` | `/orders` | Publik (Mahasiswa) | Kirim pesanan + `items[]` |
| `POST` | `/login` | Publik | Verifikasi kredensial → token |
| `POST` | `/menus`, `/stalls` | Bearer token | Admin (keduanya); Pemilik Lapak (`/menus` miliknya) |
| `PUT`, `DELETE` | `/menus/:id` | Bearer token | Admin; Pemilik Lapak hanya menu `stallId`-nya |
| `PUT` | `/stalls/:id` | Bearer token | Admin; Pemilik Lapak hanya profil lapaknya |
| `POST`, `DELETE` | `/stalls`, `/stalls/:id` | Admin | Tambah/hapus lapak |
| `PUT`, `PATCH` | `/tables/:id` | Admin | Tandai meja kosong/terisi |

> `clientOrderId` (UUID) mencegah duplikasi pesanan bila `POST /orders` diulang saat jaringan gagal. Tanpa token → `401`; di luar wewenang peran → `403`.
