export const API = location.origin;

function storageGet(key){ try { return localStorage.getItem(key) || ''; } catch { return ''; } }
function storageSet(key, val){ try { localStorage.setItem(key, val); } catch {} }
function storageDel(key){ try { localStorage.removeItem(key); } catch {} }

export let token = storageGet('kantinku_token');
export let user = (() => { try { return JSON.parse(storageGet('kantinku_user') || 'null'); } catch { return null; } })();

export function setSession(newToken, newUser) {
  token = newToken;
  user = newUser;
  storageSet('kantinku_token', token);
  storageSet('kantinku_user', JSON.stringify(user));
}
export function clearSession() {
  token = '';
  user = null;
  storageDel('kantinku_token');
  storageDel('kantinku_user');
}

export let editMenuId = '';
export let editStallId = '';
export function setEditMenuId(id) { editMenuId = id || ''; }
export function setEditStallId(id) { editStallId = id || ''; }

let toastTimer;
export function toast(message, isError=false) {
  const el = document.getElementById('toast');
  el.textContent = message;
  el.classList.remove('hidden');
  el.classList.toggle('error', isError);
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.add('hidden'), 3200);
}

export const esc = (s='') =>
  String(s).replace(/[&<>"']/g, m => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[m]));
export const rp = (n) => 'Rp ' + Number(n||0).toLocaleString('id-ID');
export const table = (head, body, hint) =>
  `<div class="table-wrap"><table><thead><tr>${head}</tr></thead><tbody>${body}</tbody></table></div>` +
  (hint ? '<div class="scroll-hint">Geser tabel untuk melihat kolom lain</div>' : '');
export const loading = (id) => {
  const el = document.getElementById(id);
  if (el) el.innerHTML = '<p class="state" role="status">Memuat data...</p>';
};
export const errorState = (id, msg, view) => {
  const el = document.getElementById(id);
  if (el) el.innerHTML = `<div class="state error" role="alert">${esc(msg)} <button type="button" class="small secondary" data-action="retry" data-view="${view}">Coba Lagi</button></div>`;
};

export async function api(path, opts={}) {
  const headers = { ...(token ? {Authorization:'Bearer '+token} : {}), ...(opts.headers||{}) };
  if (opts.body && !(opts.body instanceof FormData)) headers['Content-Type'] = 'application/json';
  const res = await fetch(API + path, { ...opts, headers });
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && path !== '/login' && path !== '/register') {
    clearSession();
    window.dispatchEvent(new Event('kantinku:unauthorized'));
  }
  if (!res.ok) throw new Error(data.error || ('HTTP '+res.status));
  return data;
}

export async function run(fn, successMsg='') {
  try { const result = await fn(); if (successMsg) toast(successMsg); return result; }
  catch(e) { toast(e.message || 'Terjadi kesalahan', true); return null; }
}

export function onViewClick(ac, handler) {
  document.getElementById('view').addEventListener('click', (e) => {
    const btn = e.target.closest('[data-action]');
    if (btn) handler(btn, e);
  }, { signal: ac.signal });
}
