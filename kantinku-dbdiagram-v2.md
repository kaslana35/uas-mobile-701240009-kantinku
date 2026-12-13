# Skema DBML (`dbdiagram.io`) — **KantinKu** (v2 — REST API + SQLite)

Salin kode DBML di bawah ini dan tempel (*paste*) langsung ke **[dbdiagram.io](https://dbdiagram.io)** untuk menghasilkan diagram ERD interaktif yang bisa diekspor ke PNG/PDF untuk Bab 3 Laporan UAS.

```dbml
Project KantinKu {
  database_type: 'SQLite'
  Note: 'Skema database lokal SQLite (cache offline) yang dipetakan 1:1 dengan JSON REST API pada aplikasi KantinKu.'
}

Table menus {
  id text [pk, note: 'ID unik menu dari REST API atau ID sementara lokal']
  name text [not null, note: 'Nama makanan/minuman']
  category text [not null, note: 'Makanan, Minuman, atau Snack']
  price integer [not null, note: 'Harga satuan dalam Rupiah']
  description text [note: 'Deskripsi singkat menu']
  image_url text [note: 'Path aset lokal (assets/images/...) atau URL gambar']
  rating real [not null, default: 4.8, note: 'Nilai rating ringkas (read-only) untuk tampilan Detail Menu']
  review_count integer [not null, default: 0, note: 'Jumlah ulasan (read-only) untuk tampilan Detail Menu']
  review_preview_1 text [note: 'Cuplikan ulasan pertama (read-only, maks. 2 cuplikan)']
  review_preview_2 text [note: 'Cuplikan ulasan kedua (read-only)']
  is_available integer [not null, default: 1, note: '1 = Tersedia, 0 = Habis (menonaktifkan tombol pesan)']
  is_synced integer [not null, default: 0, note: '1 = Tersinkron ke REST API, 0 = Menunggu sync']
  pending_delete integer [not null, default: 0, note: 'Metadata cache lokal: 1 = hapus offline menunggu DELETE ke REST API (tidak dikirim dalam JSON)']
  updated_at text [not null, note: 'Timestamp ISO-8601 pembaruan terakhir']
}

Table orders {
  id text [pk, note: 'ID unik pesanan, misal ORD-20261212-001']
  customer_name text [note: 'Nama pemesan (opsional)']
  total_items integer [not null, note: 'Total kuantitas seluruh item']
  total_price integer [not null, note: 'Total bayar dalam Rupiah']
  payment_method text [not null, note: 'Nilai valid: tunai atau qris']
  payment_status text [not null, note: 'Menunggu Pembayaran di Kantin atau Lunas (QRIS)']
  is_synced integer [not null, default: 0, note: '1 = Terkirim ke REST API, 0 = Tersimpan Lokal']
  created_at text [not null, note: 'Timestamp ISO-8601 waktu pemesanan']
}

Table order_items {
  id integer [pk, increment, note: 'Auto increment ID baris']
  order_id text [not null, ref: > orders.id, note: 'Foreign Key ke tabel orders (ON DELETE CASCADE)']
  menu_id text [not null, ref: > menus.id, note: 'Foreign Key ke tabel menus (ON DELETE RESTRICT)']
  menu_name text [not null, note: 'Snapshot nama menu saat dipesan']
  unit_price integer [not null, note: 'Snapshot harga satuan saat dipesan']
  quantity integer [not null, note: 'Jumlah item dipesan']
  subtotal integer [not null, note: 'Hasil unit_price * quantity']
  note text [note: 'Catatan pembeli opsional, misal: tidak pedas / es sedikit']
}
```
