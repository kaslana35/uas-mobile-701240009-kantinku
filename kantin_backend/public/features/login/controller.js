import { api, setSession } from '/js/core.js';

const $ = (id) => document.getElementById(id);

export function mount({ go, onLoggedIn }) {
  const ac = new AbortController();
  const link = document.createElement('link');
  link.rel = 'stylesheet';
  link.href = '/features/login/login.css';
  document.head.appendChild(link);

  const form = $('loginForm');
  const userEl = $('username');
  const passEl = $('password');
  const errorEl = $('loginError');
  const btn = $('loginBtn');
  const toggle = $('togglePassword');

  toggle.addEventListener('click', () => {
    const show = passEl.type === 'password';
    passEl.type = show ? 'text' : 'password';
    toggle.textContent = show ? 'Sembunyikan' : 'Tampilkan';
    toggle.setAttribute('aria-label', show ? 'Sembunyikan password' : 'Tampilkan password');
    toggle.setAttribute('aria-pressed', String(show));
  }, { signal: ac.signal });

  document.querySelectorAll('.account-chip').forEach(chip =>
    chip.addEventListener('click', () => {
      userEl.value = chip.dataset.username || '';
      passEl.value = chip.dataset.password || '';
      errorEl.textContent = '';
      btn.focus();
    }, { signal: ac.signal })
  );

  document.querySelector('[data-action="go-register"]').addEventListener('click',
    () => go('register'), { signal: ac.signal });

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    errorEl.textContent = '';
    const username = userEl.value.trim();
    const password = passEl.value;
    if (!username || !password) {
      errorEl.textContent = 'Username dan password wajib diisi.';
      (username ? passEl : userEl).focus();
      return;
    }
    btn.disabled = true;
    btn.textContent = 'Masuk...';
    try {
      const data = await api('/login', { method: 'POST', body: JSON.stringify({ username, password }) });
      setSession(data.token, data);
      onLoggedIn();
    } catch (err) {
      errorEl.textContent = err.message || 'Login gagal';
    } finally {
      if (!ac.signal.aborted) {
        btn.disabled = false;
        btn.textContent = 'Masuk';
      }
    }
  }, { signal: ac.signal });

  return () => { ac.abort(); link.remove(); };
}
