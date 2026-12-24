import { api, user, esc, table, loading, errorState, run, onViewClick } from '/js/core.js';

export function mount() {
  const ac = new AbortController();

  async function loadTables() {
    loading('tables');
    try {
      const tables = await api('/tables');
      const rows = tables.map(t => `
        <tr>
          <td>${esc(t.number || t.id)}</td>
          <td>${esc(t.capacity)}</td>
          <td><span class="pill ${t.isOccupied ? '' : 'ok'}">${t.isOccupied ? 'Terisi' : 'Kosong'}</span></td>
          <td>${user.role === 'admin'
            ? `<button type="button" class="small secondary" data-action="set-table" data-id="${esc(t.id)}" data-occupied="${t.isOccupied ? 0 : 1}">${t.isOccupied ? 'Kosongkan' : 'Tandai Terisi'}</button>`
            : '<span class="muted">Admin saja</span>'}</td>
        </tr>`).join('');
      document.getElementById('tables').innerHTML = table('<th>Meja</th><th>Kapasitas</th><th>Status</th><th>Aksi</th>',
        rows || '<tr><td colspan="4" class="state">Belum ada meja.</td></tr>');
    } catch (e) { errorState('tables', 'Gagal memuat meja: ' + e.message, 'tables'); }
  }

  onViewClick(ac, (btn) => {
    const { action, id } = btn.dataset;
    if (action === 'retry' && btn.dataset.view === 'tables') loadTables();
    else if (action === 'set-table') {
      run(async () => {
        await api('/tables/'+encodeURIComponent(id), {
          method: 'PATCH',
          body: JSON.stringify({ isOccupied: btn.dataset.occupied === '1' }),
        });
        loadTables();
      }, 'Status meja diperbarui');
    }
  });
  loadTables();
  return () => ac.abort();
}
