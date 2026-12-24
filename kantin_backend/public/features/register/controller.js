import { api, setSession } from '/js/core.js';

const $ = (id) => document.getElementById(id);

export function mount({ go, onLoggedIn }) {
  const ac = new AbortController();
  const link = document.createElement('link');
  link.rel = 'stylesheet';
  link.href = '/features/login/login.css';
  document.head.appendChild(link);

  const form = $('registerForm');
  const nameEl = $('rName');
  const userEl = $('rUsername');
  const passEl = $('rPassword');
  const stallEl = $('rStall');
  const errorEl = $('registerError');
  const btn = $('registerBtn');
  const toggle = $('rTogglePassword');

  toggle.addEventListener('click', () => {
    const show = passEl.type === 'password';
    passEl.type = show ? 'text' : 'password';
    toggle.textContent = show ? 'Sembunyikan' : 'Tampilkan';
    toggle.setAttribute('aria-label', show ? 'Sembunyikan password' : 'Tampilkan password');
    toggle.setAttribute('aria-pressed', String(show));
  }, { signal: ac.signal });

  $('backToLoginBtn').addEventListener('click', () => go('login'), { signal: ac.signal });

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    errorEl.textContent = '';
    const displayName = nameEl.value.trim();
    const username = userEl.value.trim();
    const password = passEl.value;
    const stallName = stallEl.value.trim();

    if (!displayName || !username || !password || !stallName) {
      errorEl.textContent = 'Semua kolom wajib diisi.';
      (!displayName ? nameEl : !username ? userEl : !password ? passEl : stallEl).focus();
      return;
    }
    if (!/^[A-Za-z0-9._]{3,32}$/.test(username)) {
      errorEl.textContent = 'Username 3-32 karakter, hanya huruf, angka, titik, atau garis bawah.';
      userEl.focus();
      return;
    }
    if (password.length < 6) {
      errorEl.textContent = 'Password minimal 6 karakter.';
      passEl.focus();
      return;
    }

    btn.disabled = true;
    btn.textContent = 'Membuat akun...';
    try {
      const data = await api('/register', {
        method: 'POST',
        body: JSON.stringify({ displayName, username, password, stallName }),
      });
      setSession(data.token, data);
      onLoggedIn();
    } catch (err) {
      errorEl.textContent = err.message || 'Pendaftaran gagal';
    } finally {
      if (!ac.signal.aborted) {
        btn.disabled = false;
        btn.textContent = 'Buat Akun';
      }
    }
  }, { signal: ac.signal });

  return () => { ac.abort(); link.remove(); };
}
