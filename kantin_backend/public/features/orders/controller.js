import { api, user, esc, rp, table, loading, errorState, run, onViewClick } from '/js/core.js';

export function mount() {
  const ac = new AbortController();

  async function loadOrders() {
    loading('orders');
    try {
      const orders = await api('/orders');
      const mine = user.role === 'pemilik_lapak'
        ? orders.filter(o => (o.items||[]).some(it => (it.menu?.stallId) === user.stallId))
        : orders;
      const statuses = ['Diterima','Diproses','Siap Diambil','Selesai','Dibatalkan'];
      const rows = mine.map(o => {
        const items = (o.items||[]).map(it => `<li>${esc(it.quantity)}x ${esc(it.menu?.name || it.menuName || 'Item')} ${it.note ? `<span class="muted">Permintaan: ${esc(it.note)}</span>` : ''}</li>`).join('');
        const current = o.orderStatus || 'Diterima';
        const options = statuses.map(s => `<option value="${s}" ${s===current?'selected':''}>${s}</option>`).join('');
        const paid = String(o.paymentStatus || '').startsWith('Lunas');
        const canMarkPaid = o.paymentMethod==='tunai' && o.paymentStatus==='Menunggu Pembayaran di Kantin';
        return `<tr>
          <td>${esc(o.id)}<div class="muted">${esc(o.customerName||'-')} / meja ${esc(o.tableId||'-')} / ${esc((o.createdAt||'').replace('T',' ').slice(0,16))}</div>
            <div class="detail"><b>Item:</b><ul>${items || '<li>-</li>'}</ul></div>
          </td>
          <td><span class="pill ${paid ? 'ok' : ''}">${esc(o.paymentStatus)}</span></td>
          <td><span class="pill">${esc(current)}</span></td>
          <td class="nowrap">${rp(o.totalPrice)}</td>
          <td>
            <div class="actions">
              <select id="status-${esc(o.id)}" name="orderStatus" aria-label="Status pesanan ${esc(o.id)}">${options}</select>
              <button type="button" class="small secondary" data-action="set-status" data-id="${esc(o.id)}">Update</button>
              ${canMarkPaid ? `<button type="button" class="small" data-action="mark-paid" data-id="${esc(o.id)}">Tandai Lunas</button>` : ''}
            </div>
          </td>
        </tr>`;
      }).join('');
      document.getElementById('orders').innerHTML = table(
        '<th>ID dan Item</th><th>Pembayaran</th><th>Status Pesanan</th><th>Total</th><th>Aksi</th>',
        rows || '<tr><td colspan="5" class="state">Belum ada pesanan.</td></tr>', true);
    } catch (e) { errorState('orders', 'Gagal memuat pesanan: ' + e.message, 'orders'); }
  }

  onViewClick(ac, (btn) => {
    const { action, id } = btn.dataset;
    if (action === 'retry' && btn.dataset.view === 'orders') loadOrders();
    else if (action === 'set-status') {
      const status = btn.closest('tr').querySelector('select').value;
      run(async () => {
        await api('/orders/'+encodeURIComponent(id), {method:'PATCH', body: JSON.stringify({orderStatus:status})});
        loadOrders();
      }, 'Status pesanan diperbarui');
    } else if (action === 'mark-paid') {
      run(async () => {
        await api('/orders/'+encodeURIComponent(id), {method:'PATCH', body: JSON.stringify({paymentStatus:'Lunas (Tunai)'})});
        loadOrders();
      }, 'Pembayaran ditandai lunas');
    }
  });
  loadOrders();
  return () => ac.abort();
}
