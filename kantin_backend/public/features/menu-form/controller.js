import { api, token, user, editMenuId, setEditMenuId, toast, run } from '/js/core.js';

const $ = (id) => document.getElementById(id);

export function mount({ go }) {
  const ac = new AbortController();
  let menusCache = [];

  function resetMenuForm() {
    $('mId').value=''; $('mName').value=''; $('mPrice').value=''; $('mImage').value=''; $('mImageFile').value='';
    $('mAvail').value='1'; $('menuFormTitle').textContent='Tambah Menu';
    $('uploadInfo').textContent = 'Pilih foto lalu klik Upload Foto. Kosongkan foto jika tidak ingin mengubah gambar saat edit.';
    if (user?.role === 'pemilik_lapak') $('mStall').value = user.stallId || '';
  }

  async function initForm() {
    if (!editMenuId) { resetMenuForm(); return; }
    try {
      menusCache = await api('/menus');
      const m = menusCache.find(x => x.id === editMenuId);
      if (!m) { toast('Menu tidak ditemukan.', true); resetMenuForm(); return; }
      $('mId').value = m.id; $('mName').value = m.name || '';
      $('mCat').value = m.category || 'Makanan'; $('mPrice').value = m.price || 0;
      $('mStall').value = m.stallId || ''; $('mImage').value = m.imageUrl || '';
      $('mAvail').value = m.isAvailable ? '1' : '0';
      $('menuFormTitle').textContent = 'Edit Menu';
      $('uploadInfo').textContent = 'Pilih foto baru jika ingin mengganti gambar.';
    } catch (e) { toast('Gagal memuat menu: ' + e.message, true); }
  }

  $('cancelMenuBtn').addEventListener('click', () => { setEditMenuId(''); go('menus'); }, { signal: ac.signal });
  $('uploadBtn').addEventListener('click', () => run(async () => {
    const file = $('mImageFile').files[0];
    if (!file) throw new Error('Pilih file gambar dulu.');
    $('uploadInfo').textContent = 'Mengupload...';
    const fd = new FormData();
    fd.append('image', file);
    const res = await fetch(`${location.origin}/upload`, {
      method: 'POST',
      headers: token ? { Authorization: 'Bearer ' + token } : {},
      body: fd,
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(data.error || ('Upload gagal (HTTP '+res.status+')'));
    $('mImage').value = data.url || '';
    $('uploadInfo').textContent = 'Foto terupload: ' + (data.url || '');
  }, 'Foto berhasil diupload'), { signal: ac.signal });

  $('saveMenuBtn').addEventListener('click', () => run(async () => {
    const id = $('mId').value.trim();
    const existing = menusCache.find(x => x.id === id);
    const body = {
      name: $('mName').value.trim(),
      category: $('mCat').value,
      price: Number($('mPrice').value || 0),
      stallId: user.role === 'pemilik_lapak' ? user.stallId : $('mStall').value.trim(),
      imageUrl: $('mImage').value.trim() || existing?.imageUrl || null,
      isAvailable: $('mAvail').value === '1' ? 1 : 0,
      isSynced: 1,
      updatedAt: new Date().toISOString(),
    };
    if (!body.name) throw new Error('Nama menu wajib diisi');
    if (id) await api('/menus/'+encodeURIComponent(id), {method:'PUT', body: JSON.stringify(body)});
    else await api('/menus', {method:'POST', body: JSON.stringify(body)});
    setEditMenuId('');
    go('menus');
  }, 'Menu tersimpan'), { signal: ac.signal });

  initForm();
  return () => ac.abort();
}
