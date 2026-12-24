import { spawnSync } from 'node:child_process';
import { randomBytes, randomUUID, scryptSync, timingSafeEqual } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { DatabaseSync } from 'node:sqlite';
import cors from 'cors';
import express from 'express';
import multer from 'multer';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 3001);
const HOST = '0.0.0.0';
const DB_PATH = path.join(__dirname, 'db.sqlite');
const UPLOADS_DIR = path.join(__dirname, 'uploads');
const SEED_PATH = path.join(__dirname, 'seed.json');

fs.mkdirSync(UPLOADS_DIR, { recursive: true });

function setupAdbReverse() {
  const adb = process.env.ADB_PATH ||
    'C:\\Users\\Bayunt\\AppData\\Local\\Android\\Sdk\\platform-tools\\adb.exe';
  const result = spawnSync(adb, ['reverse', `tcp:${PORT}`, `tcp:${PORT}`], {
    encoding: 'utf8',
    windowsHide: true,
  });
  if (result.error) {
    console.log(`adb reverse dilewati: ${result.error.message}`);
    return;
  }
  if (result.status !== 0) {
    console.log(`adb reverse gagal (HP tidak tersambung?): ${(result.stderr || result.stdout || '').trim()}`);
    return;
  }
  console.log(`adb reverse: tcp:${PORT} -> tcp:${PORT}`);
}

const db = new DatabaseSync(DB_PATH);
db.exec('PRAGMA journal_mode = WAL;');

db.exec(`
CREATE TABLE IF NOT EXISTS stalls (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  ownerName TEXT,
  location TEXT,
  isAvailable INTEGER NOT NULL DEFAULT 1,
  isSynced INTEGER NOT NULL DEFAULT 1,
  updatedAt TEXT
);
CREATE TABLE IF NOT EXISTS menus (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  stallId TEXT NOT NULL,
  price INTEGER NOT NULL,
  description TEXT,
  imageUrl TEXT,
  rating REAL NOT NULL DEFAULT 0,
  reviewCount INTEGER NOT NULL DEFAULT 0,
  reviewPreview1 TEXT,
  reviewPreview2 TEXT,
  isAvailable INTEGER NOT NULL DEFAULT 1,
  isSynced INTEGER NOT NULL DEFAULT 1,
  updatedAt TEXT
);
CREATE TABLE IF NOT EXISTS tables (
  id TEXT PRIMARY KEY,
  number TEXT NOT NULL,
  capacity INTEGER NOT NULL DEFAULT 2,
  isOccupied INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  password TEXT NOT NULL,
  role TEXT NOT NULL,
  displayName TEXT NOT NULL,
  stallId TEXT
);
CREATE TABLE IF NOT EXISTS orders (
  id TEXT PRIMARY KEY,
  clientOrderId TEXT,
  tableId TEXT,
  customerName TEXT,
  totalItems INTEGER NOT NULL DEFAULT 0,
  totalPrice INTEGER NOT NULL DEFAULT 0,
  paymentMethod TEXT NOT NULL,
  paymentStatus TEXT NOT NULL,
  orderStatus TEXT NOT NULL DEFAULT 'Diterima',
  isSynced INTEGER NOT NULL DEFAULT 0,
  createdAt TEXT,
  items TEXT NOT NULL DEFAULT '[]'
);
CREATE INDEX IF NOT EXISTS idx_orders_client_order_id ON orders(clientOrderId);
CREATE INDEX IF NOT EXISTS idx_orders_status_created ON orders(orderStatus, createdAt);
CREATE INDEX IF NOT EXISTS idx_menus_stall_id ON menus(stallId);
`);

function tableCount(name) {
  // Hanya tabel internal yang diizinkan, tanpa interpolasi input luar.
  const sql = name === 'stalls'
    ? 'SELECT COUNT(*) as c FROM stalls'
    : name === 'menus'
      ? 'SELECT COUNT(*) as c FROM menus'
      : null;
  if (!sql) throw new Error('Tabel tidak dikenal');
  return db.prepare(sql).get().c;
}

function hashPassword(password) {
  const salt = randomBytes(16).toString('hex');
  const hash = scryptSync(password, salt, 64).toString('hex');
  return `scrypt$${salt}$${hash}`;
}

function verifyPassword(password, stored) {
  const parts = String(stored || '').split('$');
  if (parts.length !== 3 || parts[0] !== 'scrypt') return false;
  const expected = Buffer.from(parts[2], 'hex');
  if (expected.length !== 64) return false;
  const actual = scryptSync(password, parts[1], expected.length);
  return timingSafeEqual(expected, actual);
}

const bad = (res, msg) => res.status(400).json({ error: msg });
const isObj = (v) => !!v && typeof v === 'object' && !Array.isArray(v);
const cleanStr = (v, max = 120) => (typeof v === 'string' ? v.trim().slice(0, max) : '');
const validImageUrl = (v) => {
  if (v === null || v === undefined || v === '') return true;
  return typeof v === 'string' && (/^https?:\/\//i.test(v) || /^\/uploads\/[A-Za-z0-9._-]+$/.test(v));
};
const validId = (v) => typeof v === 'string' && /^[A-Za-z0-9_-]{2,32}$/.test(v);
const isBoolLike = (v) => typeof v === 'boolean' || v === 0 || v === 1;
const ALLOWED_PAY = ['Menunggu Pembayaran di Kantin', 'Lunas (Tunai)', 'Lunas (QRIS)'];
const ALLOWED_ORDER_STATUS = ['Diterima', 'Diproses', 'Siap Diambil', 'Selesai', 'Dibatalkan'];

function validateStallInput(s) {
  if (!isObj(s)) return 'Body harus berupa objek';
  if (!cleanStr(s.name, 120)) return 'Nama lapak wajib diisi';
  if (s.id !== undefined && !validId(s.id)) return 'ID lapak tidak valid';
  if (s.ownerName !== undefined && s.ownerName !== null && typeof s.ownerName !== 'string') return 'Nama pemilik tidak valid';
  if (s.location !== undefined && s.location !== null && typeof s.location !== 'string') return 'Lokasi tidak valid';
  return null;
}

function validateMenuInput(m) {
  if (!isObj(m)) return 'Body harus berupa objek';
  if (!cleanStr(m.name, 120)) return 'Nama menu wajib diisi';
  if (!['Makanan', 'Minuman', 'Snack'].includes(m.category)) return 'Kategori harus Makanan, Minuman, atau Snack';
  const price = Number(m.price);
  if (!Number.isFinite(price) || price < 0 || price > 100000000) return 'Harga harus angka antara 0 dan 100000000';
  if (m.stallId === undefined || !db.prepare('SELECT 1 FROM stalls WHERE id=?').get(m.stallId)) {
    return 'Stall ID tidak ditemukan';
  }
  if (!validImageUrl(m.imageUrl)) return 'Format URL gambar tidak diizinkan';
  return null;
}

function seed() {
  if (!fs.existsSync(SEED_PATH)) return;
  const raw = fs.readFileSync(SEED_PATH, 'utf8').replace(/^\uFEFF/, '');
  const data = JSON.parse(raw);

  const insertStall = db.prepare(`INSERT OR IGNORE INTO stalls
    (id,name,ownerName,location,isAvailable,isSynced,updatedAt)
    VALUES (@id,@name,@ownerName,@location,@isAvailable,@isSynced,@updatedAt)`);
  for (const s of data.stalls || []) {
    insertStall.run({
      id: s.id, name: s.name, ownerName: s.ownerName ?? null,
      location: s.location ?? null, isAvailable: s.isAvailable ? 1 : 0,
      isSynced: s.isSynced ? 1 : 0, updatedAt: s.updatedAt ?? null,
    });
  }

  const insertMenu = db.prepare(`INSERT OR IGNORE INTO menus
    (id,name,category,stallId,price,description,imageUrl,rating,reviewCount,reviewPreview1,reviewPreview2,isAvailable,isSynced,updatedAt)
    VALUES (@id,@name,@category,@stallId,@price,@description,@imageUrl,@rating,@reviewCount,@reviewPreview1,@reviewPreview2,@isAvailable,@isSynced,@updatedAt)`);
  for (const m of data.menus || []) {
    insertMenu.run({
      id: m.id, name: m.name, category: m.category, stallId: m.stallId,
      price: m.price, description: m.description ?? null, imageUrl: m.imageUrl ?? null,
      rating: m.rating ?? 0, reviewCount: m.reviewCount ?? 0,
      reviewPreview1: m.reviewPreview1 ?? null, reviewPreview2: m.reviewPreview2 ?? null,
      isAvailable: m.isAvailable ? 1 : 0, isSynced: m.isSynced ? 1 : 0, updatedAt: m.updatedAt ?? null,
    });
  }

  const insertTable = db.prepare(`INSERT OR IGNORE INTO tables
    (id,number,capacity,isOccupied) VALUES (@id,@number,@capacity,@isOccupied)`);
  for (const t of data.tables || []) {
    insertTable.run({ id: t.id, number: t.number, capacity: t.capacity ?? 2, isOccupied: t.isOccupied ? 1 : 0 });
  }

  const insertUser = db.prepare(`INSERT OR IGNORE INTO users
    (id,username,password,role,displayName,stallId)
    VALUES (@id,@username,@password,@role,@displayName,@stallId)`);
  for (const u of data.users || []) {
    insertUser.run({
      id: u.id, username: u.username, password: hashPassword(u.password),
      role: u.role, displayName: u.displayName, stallId: u.stallId ?? null,
    });
  }

  const insertOrder = db.prepare(`INSERT OR IGNORE INTO orders
    (id,clientOrderId,tableId,customerName,totalItems,totalPrice,paymentMethod,paymentStatus,orderStatus,isSynced,createdAt,items)
    VALUES (@id,@clientOrderId,@tableId,@customerName,@totalItems,@totalPrice,@paymentMethod,@paymentStatus,@orderStatus,@isSynced,@createdAt,@items)`);
  for (const o of data.orders || []) {
    insertOrder.run({
      id: o.id, clientOrderId: o.clientOrderId ?? null, tableId: o.tableId ?? null,
      customerName: o.customerName ?? '', totalItems: o.totalItems ?? 0,
      totalPrice: o.totalPrice ?? 0, paymentMethod: o.paymentMethod,
      paymentStatus: o.paymentStatus, orderStatus: o.orderStatus ?? 'Diterima',
      isSynced: o.isSynced ? 1 : 0, createdAt: o.createdAt ?? null,
      items: JSON.stringify(o.items || []),
    });
  }
}

if (tableCount('stalls') === 0 && tableCount('menus') === 0) {
  seed();
  console.log('Seed data dimuat ke SQLite.');
}

function rowToMenu(row) {
  return { ...row, isAvailable: row.isAvailable ? 1 : 0, isSynced: row.isSynced ? 1 : 0 };
}
function rowToStall(row) {
  return { ...row, isAvailable: row.isAvailable ? 1 : 0, isSynced: row.isSynced ? 1 : 0 };
}
function rowToTable(row) {
  return { ...row, isOccupied: !!row.isOccupied };
}
function rowToOrder(row) {
  let items = [];
  try { items = JSON.parse(row.items || '[]'); } catch { items = []; }
  return {
    ...row,
    isSynced: row.isSynced ? 1 : 0,
    items,
  };
}

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use('/uploads', express.static(UPLOADS_DIR));
app.use(express.static(path.join(__dirname, 'public'), {
  etag: true,
  setHeaders: (res) => res.setHeader('Cache-Control', 'no-cache'),
}));

const AUTO_FINISH_MINUTES = 45;

function autoFinishExpiredOrders() {
  const rows = db.prepare("SELECT id,tableId,createdAt FROM orders WHERE orderStatus NOT IN ('Selesai','Dibatalkan')").all();
  const now = Date.now();
  const expiredIds = [];
  const tableIds = new Set();
  for (const row of rows) {
    const created = Date.parse(row.createdAt || '');
    if (Number.isNaN(created)) continue;
    if (now - created >= AUTO_FINISH_MINUTES * 60 * 1000) {
      expiredIds.push(row.id);
      if (row.tableId) tableIds.add(row.tableId);
    }
  }
  if (expiredIds.length === 0) return;
  const orderPlaceholders = expiredIds.map(() => '?').join(',');
  db.prepare(`UPDATE orders SET orderStatus='Selesai' WHERE id IN (${orderPlaceholders})`).run(...expiredIds);
  const tIds = Array.from(tableIds);
  if (tIds.length > 0) {
    db.prepare(`UPDATE tables SET isOccupied=0 WHERE id IN (${tIds.map(() => '?').join(',')})`).run(...tIds);
  }
}

const sessions = new Map(); // token -> { user, exp }
const SESSION_TTL_MS = 24 * 60 * 60 * 1000;

function currentUser(req) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  const entry = sessions.get(token);
  if (!entry) return null;
  if (Date.now() >= entry.exp) { sessions.delete(token); return null; }
  return entry.user;
}

function createSession(user) {
  const token = randomUUID();
  sessions.set(token, { user, exp: Date.now() + SESSION_TTL_MS });
  return token;
}

function requireAuth(req, res) {
  const user = currentUser(req);
  if (!user) {
    res.status(401).json({ error: 'Login diperlukan untuk operasi ini' });
    return null;
  }
  return user;
}

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, UPLOADS_DIR),
  filename: (_req, file, cb) => {
    const ext = (path.extname(file.originalname || '').toLowerCase() || '.png').replace(/[^a-z0-9.]/g, '');
    cb(null, `${Date.now()}-${randomUUID().slice(0, 8)}${ext}`);
  },
});
const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    const ok = ['image/png', 'image/jpeg', 'image/jpg', 'image/webp'].includes(file.mimetype);
    cb(ok ? null : new Error('Format gambar harus PNG/JPG/WEBP'), ok);
  },
});

// Request log
app.use((req, res, next) => {
  const started = Date.now();
  res.on('finish', () => {
    const time = new Date().toLocaleTimeString('id-ID', { hour12: false });
    const color = res.statusCode >= 400 ? '\x1b[31m' : '\x1b[32m';
    console.log(`\x1b[90m[${time}]\x1b[0m ${req.method.padEnd(6)} ${req.originalUrl} ${color}${res.statusCode}\x1b[0m \x1b[90m${Date.now() - started}ms\x1b[0m`);
  });
  next();
});

app.get('/api', (_req, res) => {
  res.json({
    name: 'KantinKu Backend',
    endpoints: ['/login', '/register', '/stalls', '/menus', '/orders', '/tables', '/upload', '/uploads/:file', '/reports/revenue'],
    panel: '/',
  });
});

// --- Auth ---
app.post('/login', (req, res) => {
  const body = isObj(req.body) ? req.body : {};
  const username = cleanStr(body.username, 32);
  const password = typeof body.password === 'string' ? body.password : '';
  const user = db.prepare('SELECT * FROM users WHERE username = ?').get(username);
  // Jalankan scrypt juga saat user tidak ada agar waktu respons tidak membocorkan keberadaan username.
  const dummy = 'scrypt$00000000000000000000000000000000$' + '00'.repeat(64);
  const ok = verifyPassword(password, user ? user.password : dummy);
  if (!user || !ok) return res.status(401).json({ error: 'Username atau password salah' });
  res.json({ token: createSession(user), username: user.username, role: user.role, displayName: user.displayName, stallId: user.stallId || '' });
});

app.post('/register', (req, res) => {
  if (!isObj(req.body)) return bad(res, 'Body harus berupa objek');
  const username = cleanStr(req.body.username, 32);
  const password = typeof req.body.password === 'string' ? req.body.password : '';
  const displayName = cleanStr(req.body.displayName, 80);
  const stallName = cleanStr(req.body.stallName, 120);
  if (!/^[A-Za-z0-9._]{3,32}$/.test(username)) {
    return bad(res, 'Username 3-32 karakter, hanya huruf, angka, titik, atau garis bawah');
  }
  if (password.length < 6 || password.length > 128) return bad(res, 'Password wajib 6-128 karakter');
  if (!displayName) return bad(res, 'Nama pemilik wajib diisi');
  if (!stallName) return bad(res, 'Nama lapak wajib diisi');
  if (db.prepare('SELECT 1 FROM users WHERE username=?').get(username)) {
    return bad(res, 'Username sudah digunakan');
  }

  const stallId = 'S-' + randomUUID().slice(0, 8);
  const userId = randomUUID().slice(0, 8);
  const now = new Date().toISOString();
  db.exec('BEGIN');
  try {
    db.prepare(`INSERT INTO stalls (id,name,ownerName,location,isAvailable,isSynced,updatedAt)
      VALUES (?,?,?,?,1,1,?)`).run(stallId, stallName, displayName, null, now);
    db.prepare(`INSERT INTO users (id,username,password,role,displayName,stallId)
      VALUES (?,?,?,'pemilik_lapak',?,?)`).run(userId, username, hashPassword(password), displayName, stallId);
    db.exec('COMMIT');
  } catch (err) {
    db.exec('ROLLBACK');
    throw err;
  }

  const created = db.prepare('SELECT * FROM users WHERE id=?').get(userId);
  res.status(201).json({
    token: createSession(created),
    username: created.username,
    role: created.role,
    displayName: created.displayName,
    stallId: created.stallId,
  });
});

// --- Upload ---
app.post('/upload', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  upload.single('image')(req, res, (err) => {
    if (err) return res.status(400).json({ error: err.message });
    if (!req.file) return res.status(400).json({ error: 'File gambar wajib diunggah' });
    const base = `${req.protocol}://${req.get('host')}`;
    res.status(201).json({ url: `${base}/uploads/${req.file.filename}` });
  });
});

// --- Stalls ---
app.get('/stalls', (_req, res) => {
  const rows = db.prepare('SELECT * FROM stalls').all();
  res.json(rows.map(rowToStall));
});

app.post('/stalls', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  if (user.role !== 'admin') return res.status(403).json({ error: 'Hanya admin yang dapat menambah lapak' });
  const s = isObj(req.body) ? req.body : {};
  const err = validateStallInput(s);
  if (err) return bad(res, err);
  const id = s.id || 'S-' + randomUUID().slice(0, 8);
  if (db.prepare('SELECT 1 FROM stalls WHERE id=?').get(id)) return bad(res, 'ID lapak sudah digunakan');
  db.prepare(`INSERT INTO stalls (id,name,ownerName,location,isAvailable,isSynced,updatedAt)
    VALUES (@id,@name,@ownerName,@location,@isAvailable,@isSynced,@updatedAt)`).run({
      id, name: cleanStr(s.name, 120),
      ownerName: s.ownerName ? cleanStr(s.ownerName, 80) : null,
      location: s.location ? cleanStr(s.location, 120) : null,
      isAvailable: s.isAvailable ? 1 : 0, isSynced: s.isSynced ? 1 : 0, updatedAt: s.updatedAt ?? new Date().toISOString(),
    });
  res.status(201).json(rowToStall(db.prepare('SELECT * FROM stalls WHERE id=?').get(id)));
});

app.put('/stalls/:id', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  const id = req.params.id;
  const existing = db.prepare('SELECT * FROM stalls WHERE id=?').get(id);
  if (!existing) return res.status(404).json({ error: 'Lapak tidak ditemukan' });
  if (!(user.role === 'admin' || (user.role === 'pemilik_lapak' && user.stallId === id))) {
    return res.status(403).json({ error: 'Tidak memiliki akses ke lapak ini' });
  }
  if (!isObj(req.body)) return bad(res, 'Body harus berupa objek');
  const s = { ...existing, ...req.body, id };
  const err = validateStallInput(s);
  if (err) return bad(res, err);
  s.name = cleanStr(s.name, 120);
  s.ownerName = s.ownerName ? cleanStr(s.ownerName, 80) : null;
  s.location = s.location ? cleanStr(s.location, 120) : null;
  db.prepare(`UPDATE stalls SET name=@name,ownerName=@ownerName,location=@location,isAvailable=@isAvailable,isSynced=@isSynced,updatedAt=@updatedAt WHERE id=@id`)
    .run({
      id, name: s.name, ownerName: s.ownerName ?? null, location: s.location ?? null,
      isAvailable: s.isAvailable ? 1 : 0, isSynced: s.isSynced ? 1 : 0, updatedAt: s.updatedAt ?? new Date().toISOString(),
    });
  res.json(rowToStall(db.prepare('SELECT * FROM stalls WHERE id=?').get(id)));
});

app.delete('/stalls/:id', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  if (user.role !== 'admin') return res.status(403).json({ error: 'Hanya admin yang dapat menghapus lapak' });
  db.prepare('DELETE FROM stalls WHERE id=?').run(req.params.id);
  res.json({});
});

// --- Menus ---
app.get('/menus', (req, res) => {
  const { stallId } = req.query;
  const rows = stallId
    ? db.prepare('SELECT * FROM menus WHERE stallId=?').all(stallId)
    : db.prepare('SELECT * FROM menus').all();
  res.json(rows.map(rowToMenu));
});

app.post('/menus', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  if (!['admin', 'pemilik_lapak'].includes(user.role)) return res.status(403).json({ error: 'Peran tidak diizinkan' });
  const m = isObj(req.body) ? req.body : {};
  if (user.role === 'pemilik_lapak' && m.stallId && m.stallId !== user.stallId) {
    return res.status(403).json({ error: 'Tidak dapat menambah menu ke lapak lain' });
  }
  const id = m.id || 'M-' + randomUUID().slice(0, 8);
  const stallId = user.role === 'pemilik_lapak' ? user.stallId : m.stallId;
  const err = validateMenuInput({ ...m, stallId });
  if (err) return bad(res, err);
  db.prepare(`INSERT INTO menus (id,name,category,stallId,price,description,imageUrl,rating,reviewCount,reviewPreview1,reviewPreview2,isAvailable,isSynced,updatedAt)
    VALUES (@id,@name,@category,@stallId,@price,@description,@imageUrl,@rating,@reviewCount,@reviewPreview1,@reviewPreview2,@isAvailable,@isSynced,@updatedAt)`).run({
      id, name: cleanStr(m.name, 120), category: m.category, stallId, price: Number(m.price),
      description: m.description ? cleanStr(m.description, 500) : null, imageUrl: m.imageUrl || null,
      rating: m.rating ?? 0, reviewCount: m.reviewCount ?? 0,
      reviewPreview1: m.reviewPreview1 ?? null, reviewPreview2: m.reviewPreview2 ?? null,
      isAvailable: m.isAvailable ? 1 : 0, isSynced: m.isSynced ? 1 : 0, updatedAt: m.updatedAt ?? new Date().toISOString(),
    });
  res.status(201).json(rowToMenu(db.prepare('SELECT * FROM menus WHERE id=?').get(id)));
});

app.put('/menus/:id', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  const id = req.params.id;
  const existing = db.prepare('SELECT * FROM menus WHERE id=?').get(id);
  if (!existing) return res.status(404).json({ error: 'Menu tidak ditemukan' });
  if (user.role === 'pemilik_lapak' && existing.stallId !== user.stallId) {
    return res.status(403).json({ error: 'Menu bukan milik lapak Anda' });
  }
  if (user.role !== 'admin' && user.role !== 'pemilik_lapak') {
    return res.status(403).json({ error: 'Peran tidak diizinkan' });
  }
  if (!isObj(req.body)) return bad(res, 'Body harus berupa objek');
  const m = { ...existing, ...req.body, id };
  if (user.role === 'pemilik_lapak') m.stallId = user.stallId; // cannot move to other stall
  const err = validateMenuInput(m);
  if (err) return bad(res, err);
  m.name = cleanStr(m.name, 120);
  m.price = Number(m.price);
  db.prepare(`UPDATE menus SET name=@name,category=@category,stallId=@stallId,price=@price,description=@description,imageUrl=@imageUrl,rating=@rating,reviewCount=@reviewCount,reviewPreview1=@reviewPreview1,reviewPreview2=@reviewPreview2,isAvailable=@isAvailable,isSynced=@isSynced,updatedAt=@updatedAt WHERE id=@id`)
    .run({
      id, name: m.name, category: m.category, stallId: m.stallId, price: m.price,
      description: m.description ? cleanStr(m.description, 500) : null, imageUrl: m.imageUrl || null,
      rating: m.rating ?? 0, reviewCount: m.reviewCount ?? 0,
      reviewPreview1: m.reviewPreview1 ?? null, reviewPreview2: m.reviewPreview2 ?? null,
      isAvailable: m.isAvailable ? 1 : 0, isSynced: m.isSynced ? 1 : 0, updatedAt: m.updatedAt ?? new Date().toISOString(),
    });
  res.json(rowToMenu(db.prepare('SELECT * FROM menus WHERE id=?').get(id)));
});

app.delete('/menus/:id', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  const id = req.params.id;
  const existing = db.prepare('SELECT * FROM menus WHERE id=?').get(id);
  if (!existing) return res.status(404).json({ error: 'Menu tidak ditemukan' });
  if (user.role === 'pemilik_lapak' && existing.stallId !== user.stallId) {
    return res.status(403).json({ error: 'Menu bukan milik lapak Anda' });
  }
  if (user.role !== 'admin' && user.role !== 'pemilik_lapak') {
    return res.status(403).json({ error: 'Peran tidak diizinkan' });
  }
  db.prepare('DELETE FROM menus WHERE id=?').run(id);
  res.json({});
});

// --- Tables ---
app.get('/tables', (_req, res) => {
  res.json(db.prepare('SELECT * FROM tables').all().map(rowToTable));
});

function updateTable(req, res) {
  const user = currentUser(req);
  const id = req.params.id;
  const existing = db.prepare('SELECT * FROM tables WHERE id=?').get(id);
  if (!existing) return res.status(404).json({ error: 'Meja tidak ditemukan' });
  const body = isObj(req.body) ? req.body : {};

  // Publik boleh update status occupied saja (checkout / selesai makan).
  const keys = Object.keys(body);
  const onlyOccupied = keys.length > 0 && keys.every((k) => k === 'isOccupied');
  if (!user) {
    if (!onlyOccupied) return res.status(401).json({ error: 'Login diperlukan untuk operasi ini' });
    if (!isBoolLike(body.isOccupied)) return bad(res, 'isOccupied harus boolean atau 0/1');
    db.prepare('UPDATE tables SET isOccupied=? WHERE id=?').run(body.isOccupied ? 1 : 0, id);
    return res.json(rowToTable(db.prepare('SELECT * FROM tables WHERE id=?').get(id)));
  }

  if (user.role !== 'admin') return res.status(403).json({ error: 'Hanya admin yang dapat mengelola meja' });
  const t = { ...existing, ...body, id };
  if (t.number !== undefined && !cleanStr(t.number, 20)) return bad(res, 'Nomor meja tidak valid');
  if (t.capacity !== undefined && (!Number.isInteger(Number(t.capacity)) || Number(t.capacity) < 1 || Number(t.capacity) > 50)) {
    return bad(res, 'Kapasitas meja harus 1-50');
  }
  if (t.isOccupied !== undefined && !isBoolLike(t.isOccupied)) return bad(res, 'isOccupied harus boolean atau 0/1');
  db.prepare('UPDATE tables SET number=@number,capacity=@capacity,isOccupied=@isOccupied WHERE id=@id')
    .run({ id, number: cleanStr(t.number, 20), capacity: Number(t.capacity), isOccupied: t.isOccupied ? 1 : 0 });
  res.json(rowToTable(db.prepare('SELECT * FROM tables WHERE id=?').get(id)));
}
app.put('/tables/:id', updateTable);
app.patch('/tables/:id', updateTable);

// --- Reports ---
app.get('/reports/revenue', (req, res) => {
  const user = requireAuth(req, res);
  if (!user) return;
  if (!['admin', 'pemilik_lapak'].includes(user.role)) {
    return res.status(403).json({ error: 'Peran tidak diizinkan' });
  }

  autoFinishExpiredOrders();
  const orders = db.prepare('SELECT * FROM orders').all().map(rowToOrder);
  const stalls = db.prepare('SELECT * FROM stalls').all().map(rowToStall);
  const stallName = new Map(stalls.map((s) => [s.id, s.name]));

  const byStall = new Map();
  function ensure(stallId) {
    if (!byStall.has(stallId)) {
      byStall.set(stallId, {
        stallId,
        stallName: stallName.get(stallId) || stallId,
        paidRevenue: 0,
        unpaidRevenue: 0,
        soldItems: 0,
        paidOrders: 0,
        unpaidOrders: 0,
        _paidOrderIds: new Set(),
        _unpaidOrderIds: new Set(),
      });
    }
    return byStall.get(stallId);
  }

  const visibleStalls = user.role === 'pemilik_lapak'
    ? stalls.filter((s) => s.id === user.stallId)
    : stalls;
  for (const s of visibleStalls) ensure(s.id);

  for (const order of orders) {
    if (order.orderStatus === 'Dibatalkan') continue;
    const isPaid = String(order.paymentStatus || '').startsWith('Lunas');
    const isUnpaid = order.paymentStatus === 'Menunggu Pembayaran di Kantin';
    if (!isPaid && !isUnpaid) continue;

    for (const item of order.items || []) {
      const stallId = item?.menu?.stallId || item?.stallId;
      if (!stallId) continue;
      if (user.role === 'pemilik_lapak' && stallId !== user.stallId) continue;

      const qty = Number(item.quantity || 0);
      const price = Number(item?.menu?.price ?? item?.price ?? 0);
      const subtotal = qty * price;
      const row = ensure(stallId);
      row.soldItems += qty;
      if (isPaid) {
        row.paidRevenue += subtotal;
        row._paidOrderIds.add(order.id);
      } else {
        row.unpaidRevenue += subtotal;
        row._unpaidOrderIds.add(order.id);
      }
    }
  }

  const rows = Array.from(byStall.values())
    .map((r) => ({
      stallId: r.stallId,
      stallName: r.stallName,
      paidRevenue: r.paidRevenue,
      unpaidRevenue: r.unpaidRevenue,
      soldItems: r.soldItems,
      paidOrders: r._paidOrderIds.size,
      unpaidOrders: r._unpaidOrderIds.size,
    }))
    .sort((a, b) => b.paidRevenue - a.paidRevenue);

  const summary = rows.reduce((acc, r) => ({
    paidRevenue: acc.paidRevenue + r.paidRevenue,
    unpaidRevenue: acc.unpaidRevenue + r.unpaidRevenue,
    soldItems: acc.soldItems + r.soldItems,
    paidOrders: acc.paidOrders + r.paidOrders,
    unpaidOrders: acc.unpaidOrders + r.unpaidOrders,
  }), { paidRevenue: 0, unpaidRevenue: 0, soldItems: 0, paidOrders: 0, unpaidOrders: 0 });

  res.json({
    role: user.role,
    stallId: user.stallId || null,
    summary,
    byStall: rows,
  });
});

// --- Orders ---
app.get('/orders', (req, res) => {
  autoFinishExpiredOrders();
  const { clientOrderId } = req.query;
  const rows = clientOrderId
    ? db.prepare('SELECT * FROM orders WHERE clientOrderId=?').all(clientOrderId)
    : db.prepare('SELECT * FROM orders ORDER BY createdAt DESC').all();
  res.json(rows.map(rowToOrder));
});

app.post('/orders/:id/finish', (req, res) => {
  autoFinishExpiredOrders();
  const id = req.params.id;
  const existing = db.prepare('SELECT * FROM orders WHERE id=?').get(id);
  if (!existing) return res.status(404).json({ error: 'Pesanan tidak ditemukan' });
  const { clientOrderId } = req.body || {};
  // publik tapi harus cocok clientOrderId pesanan (untuk perangkat pemesan)
  if (!clientOrderId || clientOrderId !== existing.clientOrderId) {
    return res.status(403).json({ error: 'Tidak berhak menyelesaikan pesanan ini' });
  }
  db.prepare("UPDATE orders SET orderStatus='Selesai' WHERE id=?").run(id);
  if (existing.tableId) db.prepare('UPDATE tables SET isOccupied=0 WHERE id=?').run(existing.tableId);
  res.json(rowToOrder(db.prepare('SELECT * FROM orders WHERE id=?').get(id)));
});

app.post('/orders', (req, res) => {
  const o = isObj(req.body) ? req.body : {};
  if (!Array.isArray(o.items) || o.items.length === 0) return bad(res, 'Items wajib berupa array tidak kosong');
  if (!Number.isFinite(Number(o.totalItems)) || Number(o.totalItems) < 0) return bad(res, 'totalItems tidak valid');
  if (!Number.isFinite(Number(o.totalPrice)) || Number(o.totalPrice) < 0) return bad(res, 'totalPrice tidak valid');
  if (!['tunai', 'qris'].includes(o.paymentMethod)) return bad(res, 'Metode pembayaran harus tunai atau qris');
  if (!ALLOWED_PAY.includes(o.paymentStatus)) return bad(res, 'paymentStatus tidak valid');
  if (o.orderStatus !== undefined && !ALLOWED_ORDER_STATUS.includes(o.orderStatus)) return bad(res, 'orderStatus tidak valid');
  if (o.clientOrderId !== undefined && (typeof o.clientOrderId !== 'string' || o.clientOrderId.length > 80)) {
    return bad(res, 'clientOrderId tidak valid');
  }
  if (o.tableId && !db.prepare('SELECT 1 FROM tables WHERE id=?').get(o.tableId)) return bad(res, 'Meja tidak ditemukan');
  if (o.clientOrderId) {
    const existing = db.prepare('SELECT * FROM orders WHERE clientOrderId=?').get(o.clientOrderId);
    if (existing) return res.status(200).json(rowToOrder(existing));
  }
  const id = validId(o.id) ? o.id : randomUUID().slice(0, 8);
  db.prepare(`INSERT INTO orders (id,clientOrderId,tableId,customerName,totalItems,totalPrice,paymentMethod,paymentStatus,orderStatus,isSynced,createdAt,items)
    VALUES (@id,@clientOrderId,@tableId,@customerName,@totalItems,@totalPrice,@paymentMethod,@paymentStatus,@orderStatus,@isSynced,@createdAt,@items)`).run({
      id,
      clientOrderId: o.clientOrderId ?? null,
      tableId: o.tableId ?? null,
      customerName: cleanStr(o.customerName, 120),
      totalItems: Number(o.totalItems),
      totalPrice: Number(o.totalPrice),
      paymentMethod: o.paymentMethod,
      paymentStatus: o.paymentStatus,
      orderStatus: o.orderStatus ?? 'Diterima',
      isSynced: o.isSynced ? 1 : 0,
      createdAt: o.createdAt ?? new Date().toISOString(),
      items: JSON.stringify(o.items || []),
    });
  res.status(201).json(rowToOrder(db.prepare('SELECT * FROM orders WHERE id=?').get(id)));
});

function updateOrderStatus(req, res) {
  const user = requireAuth(req, res);
  if (!user) return;
  autoFinishExpiredOrders();
  const id = req.params.id;
  const existing = db.prepare('SELECT * FROM orders WHERE id=?').get(id);
  if (!existing) return res.status(404).json({ error: 'Pesanan tidak ditemukan' });

  if (user.role === 'pemilik_lapak') {
    let items = [];
    try { items = JSON.parse(existing.items || '[]'); } catch { items = []; }
    const owns = items.some((it) => (it.menu?.stallId || it.stallId) === user.stallId);
    if (!owns) return res.status(403).json({ error: 'Pesanan ini tidak berisi menu lapak Anda' });
  } else if (user.role !== 'admin') {
    return res.status(403).json({ error: 'Peran tidak diizinkan' });
  }

  if (!isObj(req.body)) return bad(res, 'Body harus berupa objek');
  const body = req.body;
  const updates = {};
  if (body.orderStatus !== undefined) {
    const allowed = ['Diterima', 'Diproses', 'Siap Diambil', 'Selesai', 'Dibatalkan'];
    if (!allowed.includes(body.orderStatus)) {
      return res.status(400).json({ error: `orderStatus tidak valid. Gunakan: ${allowed.join(', ')}` });
    }
    updates.orderStatus = body.orderStatus;
  }
  if (body.paymentStatus !== undefined) {
    const allowedPay = ['Menunggu Pembayaran di Kantin', 'Lunas (Tunai)', 'Lunas (QRIS)'];
    if (!allowedPay.includes(body.paymentStatus)) {
      return res.status(400).json({ error: `paymentStatus tidak valid. Gunakan: ${allowedPay.join(', ')}` });
    }
    updates.paymentStatus = body.paymentStatus;
  }
  if (Object.keys(updates).length === 0) {
    return res.status(400).json({ error: 'Tidak ada field yang diperbarui' });
  }

  if (updates.orderStatus !== undefined) {
    db.prepare('UPDATE orders SET orderStatus=? WHERE id=?').run(updates.orderStatus, id);
    if (['Selesai', 'Dibatalkan'].includes(updates.orderStatus) && existing.tableId) {
      db.prepare('UPDATE tables SET isOccupied=0 WHERE id=?').run(existing.tableId);
    }
  }
  if (updates.paymentStatus !== undefined) {
    db.prepare('UPDATE orders SET paymentStatus=? WHERE id=?').run(updates.paymentStatus, id);
  }
  res.json(rowToOrder(db.prepare('SELECT * FROM orders WHERE id=?').get(id)));
}
app.put('/orders/:id', updateOrderStatus);
app.patch('/orders/:id', updateOrderStatus);

app.use((err, _req, res, _next) => {
  console.error(err);
  res.status(500).json({ error: err.message || 'Internal server error' });
});

setupAdbReverse();
app.listen(PORT, HOST, () => {
  console.log(`KantinKu Backend (Express + SQLite)`);
  console.log(`http://localhost:${PORT}`);
  console.log(`POST /login | /upload | /orders | CRUD /stalls /menus /tables`);
});
