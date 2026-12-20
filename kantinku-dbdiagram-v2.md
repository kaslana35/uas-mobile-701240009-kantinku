# Skema REST API — **KantinKu** (v6 — REST-only)

Aplikasi **tidak memakai SQLite**. Penyimpanan permanen berada di mock REST API (`json-server`) dengan tiga koleksi berikut. Format ini dipakai untuk Bab 3 laporan sebagai pengganti struktur tabel SQLite.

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

## Relasi antar-koleksi

| Relasi | Kardinalitas | Keterangan |
|---|---|---|
| `stalls` → `menus` | 1 : N | `menus.stallId` merujuk `stalls.id` |
| `orders` → `items[]` | 1 : N | item disimpan sebagai snapshot di dalam order |
| `menus` → `items[]` | 1 : N | `menu` disimpan sebagai snapshot saat pemesanan |

## Endpoint

| Method | Endpoint | Fungsi |
|---|---|---|
| `GET` | `/stalls`, `/menus`, `/orders`, `/tables` | Ambil daftar |
| `PUT` | `/tables/:id` | Tandai meja terisi |
| `POST` | `/stalls`, `/menus`, `/orders` | Tambah |
| `PUT` | `/stalls/:id`, `/menus/:id` | Ubah |
| `DELETE` | `/stalls/:id`, `/menus/:id` | Hapus |

> `clientOrderId` (UUID) mencegah duplikasi pesanan bila `POST /orders` diulang saat jaringan gagal.
