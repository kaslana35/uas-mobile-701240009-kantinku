import { api, editStallId, setEditStallId, toast, run } from '/js/core.js';

const $ = (id) => document.getElementById(id);

export function mount({ go }) {
  const ac = new AbortController();
  let stallsCache = [];

  function resetStallForm() {
    $('sIdKey').value=''; $('sId').value=''; $('sName').value=''; $('sOwner').value=''; $('sLocation').value='';
    $('sAvail').value='1'; $('stallFormTitle').textContent='Tambah Lapak';
  }

  async function initForm() {
    if (!editStallId) { resetStallForm(); return; }
    try {
      stallsCache = await api('/stalls');
      const s = stallsCache.find(x => x.id === editStallId);
      if (!s) { toast('Lapak tidak ditemukan.', true); resetStallForm(); return; }
      $('sIdKey').value = s.id; $('sId').value = s.id; $('sName').value = s.name || '';
      $('sOwner').value = s.ownerName || ''; $('sLocation').value = s.location || '';
      $('sAvail').value = s.isAvailable ? '1' : '0';
      $('stallFormTitle').textContent = 'Edit Lapak';
    } catch (e) { toast('Gagal memuat lapak: ' + e.message, true); }
  }

  $('cancelStallBtn').addEventListener('click', () => { setEditStallId(''); go('stalls'); }, { signal: ac.signal });
  $('saveStallBtn').addEventListener('click', () => run(async () => {
    const key = $('sIdKey').value.trim();
    const body = {
      id: $('sId').value.trim(),
      name: $('sName').value.trim(),
      ownerName: $('sOwner').value.trim() || null,
      location: $('sLocation').value.trim() || null,
      isAvailable: $('sAvail').value === '1' ? 1 : 0,
      isSynced: 1,
      updatedAt: new Date().toISOString(),
    };
    if (!body.id || !body.name) throw new Error('ID dan nama lapak wajib diisi');
    if (key) await api('/stalls/'+encodeURIComponent(key), {method:'PUT', body: JSON.stringify(body)});
    else await api('/stalls', {method:'POST', body: JSON.stringify(body)});
    setEditStallId('');
    go('stalls');
  }, 'Lapak tersimpan'), { signal: ac.signal });

  initForm();
  return () => ac.abort();
}
