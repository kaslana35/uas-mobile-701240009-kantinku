import { api, esc, table, loading, errorState, run, onViewClick, setEditStallId } from '/js/core.js';

export function mount({ go }) {
  const ac = new AbortController();

  async function loadStalls() {
    loading('stalls');
    try {
      const stalls = await api('/stalls');
      const rows = stalls.map(s => `
        <tr>
          <td>${esc(s.id)}</td>
          <td>${esc(s.name)}</td>
          <td>${esc(s.ownerName||'-')}</td>
          <td>${esc(s.location||'-')}</td>
          <td><div class="actions">
            <button type="button" class="small secondary" data-action="edit-stall" data-id="${esc(s.id)}">Edit</button>
            <button type="button" class="small danger" data-action="del-stall" data-id="${esc(s.id)}">Hapus</button>
          </div></td>
        </tr>`).join('');
      document.getElementById('stalls').innerHTML = table('<th>ID</th><th>Nama</th><th>Pemilik</th><th>Lokasi</th><th>Aksi</th>',
        rows || '<tr><td colspan="5" class="state">Belum ada lapak.</td></tr>', true);
    } catch (e) { errorState('stalls', 'Gagal memuat lapak: ' + e.message, 'stalls'); }
  }

  onViewClick(ac, (btn) => {
    const { action, id } = btn.dataset;
    if (action === 'retry' && btn.dataset.view === 'stalls') loadStalls();
    else if (action === 'edit-stall') {
      setEditStallId(id);
      go('stall-form');
    } else if (action === 'del-stall') {
      if (confirm('Hapus lapak? Menu yang terkait tidak ikut terhapus.')) run(async () => {
        await api('/stalls/'+encodeURIComponent(id), {method:'DELETE'}); loadStalls();
      }, 'Lapak dihapus');
    }
  });

  document.getElementById('addStallBtn').addEventListener('click', () => {
    setEditStallId('');
    go('stall-form');
  }, { signal: ac.signal });

  loadStalls();
  return () => ac.abort();
}
