import { watch } from 'chokidar'
import { Low } from 'lowdb'
import { JSONFile } from 'lowdb/node'
import { NormalizedAdapter } from 'json-server/lib/adapters/normalized-adapter.js'
import { Observer } from 'json-server/lib/adapters/observer.js'
import { createApp } from 'json-server/lib/app.js'

const PORT = 3001
const HOST = '0.0.0.0'
const DB_FILE = 'db.json'

// Sama seperti inisialisasi CLI json-server, tetapi logger-nya kita aktifkan.
const adapter = new JSONFile(DB_FILE)
const db = new Low(new Observer(new NormalizedAdapter(adapter)), {})
await db.read()

const app = createApp(db)

// createApp() mendaftarkan route lebih dulu, jadi middleware biasa tidak
// akan ter Panggil. Bungkus attach (handler http) agar semua request tercatat.
const originalAttach = app.attach
app.attach = (req, res) => {
  const started = Date.now()
  const method = req.method.padEnd(6)
  const url = req.url // capture sebelum routing mengubah req.url
  let logged = false

  const writeLog = () => {
    if (logged) return
    logged = true
    const time = new Date().toLocaleTimeString('id-ID', { hour12: false })
    const color = res.statusCode >= 400 ? '\x1b[31m' : '\x1b[32m'
    console.log(
      `\x1b[90m[${time}]\x1b[0m ${method} ${url} ` +
        `${color}${res.statusCode}\x1b[0m \x1b[90m${Date.now() - started}ms\x1b[0m`,
    )
  }

  res.on('finish', writeLog)
  res.on('close', writeLog)
  originalAttach(req, res)
}

// Muat ulang saat db.json diedit manual (perilaku default json-server 1.x).
watch(DB_FILE).on('change', async () => {
  // Diam-diam memuat ulang agar log terminal tetap bersih (menimpa tulisan API).
  await db.read()
})

app.listen(
  PORT,
  () => {
    console.log(`KantinKu Mock API + log request`)
    console.log(`Index:      http://localhost:${PORT}/`)
    console.log(`Menus:      http://localhost:${PORT}/menus`)
    console.log(`Orders:     http://localhost:${PORT}/orders`)
    console.log('Tekan CTRL-C untuk stop\n')
  },
  HOST,
)
