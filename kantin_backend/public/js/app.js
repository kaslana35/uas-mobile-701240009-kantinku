import { user, clearSession } from './core.js';

const $ = (id) => document.getElementById(id);
let currentFeature = '';
let loadSeq = 0;
let cleanupCurrent = null;

function drawerFocusables() {
  return Array.from($('drawer').querySelectorAll(
    'button:not(:disabled), [href], input:not(:disabled), select:not(:disabled), [tabindex]:not([tabindex="-1"])'
  )).filter(el => !el.classList.contains('hidden') && el.getClientRects().length > 0);
}
function closeDrawer() {
  $('drawer').classList.remove('open');
  $('drawer').removeAttribute('role');
  $('drawer').removeAttribute('aria-modal');
  $('drawerBackdrop').classList.remove('open');
  document.body.classList.remove('drawer-open');
  $('menuBtn').setAttribute('aria-expanded', 'false');
}
function openDrawer() {
  $('drawer').setAttribute('role', 'dialog');
  $('drawer').setAttribute('aria-modal', 'true');
  $('drawer').classList.add('open');
  $('drawerBackdrop').classList.add('open');
  document.body.classList.add('drawer-open');
  $('menuBtn').setAttribute('aria-expanded', 'true');
}

async function showFeature(name) {
  const seq = ++loadSeq;
  currentFeature = name;
  if (cleanupCurrent) { cleanupCurrent(); cleanupCurrent = null; }
  $('view').innerHTML = '<section class="card"><p class="state" role="status">Memuat tampilan...</p></section>';
  try {
    const [html, mod] = await Promise.all([
      fetch(`/features/${name}/view.html`).then((r) => {
        if (!r.ok) throw new Error('Gagal memuat tampilan');
        return r.text();
      }),
      import(`/features/${name}/controller.js`),
    ]);
    if (seq !== loadSeq) return;
    $('view').innerHTML = html;
    cleanupCurrent = mod.mount({ go: selectTab, logout: doLogout, onLoggedIn: showApp }) || null;
  } catch (e) {
    if (seq !== loadSeq) return;
    $('view').innerHTML = `<section class="card"><div class="state error" role="alert">${e.message}
      <button type="button" class="small secondary" id="reloadViewBtn">Coba Lagi</button></div></section>`;
    $('reloadViewBtn').onclick = () => showFeature(name);
  }
}

function selectTab(tab) {
  const activeTab = tab === 'menu-form' ? 'menus' : tab === 'stall-form' ? 'stalls' : tab;
  document.querySelectorAll('#tabs [data-tab], #drawerTabs [data-tab]').forEach(b => {
    const active = b.dataset.tab === activeTab;
    b.classList.toggle('active', active);
    if (active) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
  });
  const wasOpen = $('drawer').classList.contains('open');
  closeDrawer();
  if (wasOpen) $('menuBtn').focus();
  showFeature(tab);
}

function doLogout() {
  clearSession();
  closeDrawer();
  showApp();
}

function showApp() {
  const loggedIn = !!user;
  $('tabs').classList.toggle('hidden', !loggedIn);
  $('menuBtn').classList.toggle('hidden', !loggedIn);
  if (loggedIn) {
    const label = user.username || user.displayName || '';
    $('who').textContent = label;
    $('drawerUser').textContent = label;
    $('stallsTabBtn').classList.toggle('hidden', user.role !== 'admin');
    $('drawerStallsBtn').classList.toggle('hidden', user.role !== 'admin');
  } else {
    $('who').textContent = '';
    $('drawerUser').textContent = '';
  }
  selectTab(loggedIn ? 'revenue' : 'login');
}

$('logoutBtn').onclick = doLogout;
$('drawerLogoutBtn').onclick = doLogout;
$('menuBtn').onclick = openDrawer;
$('drawerCloseBtn').onclick = () => { closeDrawer(); $('menuBtn').focus(); };
$('drawerBackdrop').onclick = closeDrawer;
document.addEventListener('keydown', (e) => {
  const drawer = $('drawer');
  if (!drawer.classList.contains('open')) return;
  if (e.key === 'Escape') {
    closeDrawer(); $('menuBtn').focus();
    return;
  }
  if (e.key !== 'Tab') return;
  const items = drawerFocusables();
  if (items.length === 0) return;
  const first = items[0], last = items[items.length - 1];
  if (!drawer.contains(document.activeElement)) {
    e.preventDefault();
    (e.shiftKey ? last : first).focus();
  } else if (e.shiftKey && document.activeElement === first) {
    e.preventDefault(); last.focus();
  } else if (!e.shiftKey && document.activeElement === last) {
    e.preventDefault(); first.focus();
  }
});
document.querySelectorAll('#tabs [data-tab], #drawerTabs [data-tab]').forEach(btn =>
  btn.onclick = () => selectTab(btn.dataset.tab));

window.addEventListener('kantinku:unauthorized', () => showApp());

showApp();
