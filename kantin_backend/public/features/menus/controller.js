import { api, user, esc, rp, table, loading, errorState, run, onViewClick, setEditMenuId } from '/js/core.js';

export function mount({ go }) {
  const ac = new AbortController();

  async function loadMenus() {
    loading('menus');
    try {
      const menus = await api('/menus');
      const mine = user.role === 'pemilik_lapak' ? menus.filter(m => m.stallId === user.stallId) : menus;
      const rows = mine.map(m => `
        <tr>
          <td>${esc(m.name)}<div class="muted">${esc(m.category||'')}</div></td>
          <td>${esc(m.stallId)}</td>
          <td class="nowrap">${rp(m.price)}</td>
          <td>${m.isAvailable ? 'Tersedia' : 'Habis'}</td>
          <td><div class="actions">
            <button type="button" class="small secondary" data-action="edit-menu" data-id="${esc(m.id)}">Edit</button>
            <button type="button" class="small danger" data-action="del-menu" data-id="${esc(m.id)}">Hapus</button>
          </div></td>
        </tr>`).join('');
      document.getElementById('menus').innerHTML = table(
        '<th>Nama</th><th>Lapak</th><th>Harga</th><th>Status</th><th>Aksi</th>',
        rows || '<tr><td colspan="5" class="state">Belum ada menu.</td></tr>', true);
    } catch (e) { errorState('menus', 'Gagal memuat menu: ' + e.message, 'menus'); }
  }

  onViewClick(ac, (btn) => {
    const { action, id } = btn.dataset;
    if (action === 'retry' && btn.dataset.view === 'menus') loadMenus();
    else if (action === 'edit-menu') {
      setEditMenuId(id);
      go('menu-form');
    } else if (action === 'del-menu') {
      if (confirm('Hapus menu?')) run(async () => {
        await api('/menus/'+encodeURIComponent(id), {method:'DELETE'}); loadMenus();
      }, 'Menu dihapus');
    }
  });

  document.getElementById('addMenuBtn').addEventListener('click', () => {
    setEditMenuId('');
    go('menu-form');
  }, { signal: ac.signal });

  loadMenus();
  return () => ac.abort();
}
