import { api, esc, rp, table, loading, errorState, onViewClick } from '/js/core.js';

export function mount() {
  const ac = new AbortController();

  async function loadRevenue() {
    loading('revenue');
    try {
      const data = await api('/reports/revenue');
      const s = data.summary || {};
      const stallRows = (data.byStall || []).map(r => `
        <tr>
          <td>${esc(r.stallName || r.stallId)}</td>
          <td class="nowrap">${rp(r.paidRevenue)}</td>
          <td class="nowrap">${rp(r.unpaidRevenue)}</td>
          <td>${Number(r.soldItems||0)}</td>
          <td class="nowrap">${Number(r.paidOrders||0)} lunas / ${Number(r.unpaidOrders||0)} belum</td>
        </tr>`).join('');
      document.getElementById('revenue').innerHTML = `
        <div class="stat-grid">
          <div class="stat"><div class="label">Pendapatan Lunas</div><div class="value">${rp(s.paidRevenue)}</div></div>
          <div class="stat"><div class="label">Belum Lunas</div><div class="value">${rp(s.unpaidRevenue)}</div></div>
          <div class="stat"><div class="label">Item Terjual</div><div class="value">${Number(s.soldItems||0)}</div></div>
        </div>
        ${table('<th>Lapak</th><th>Lunas</th><th>Belum Lunas</th><th>Item</th><th>Order</th>',
          stallRows || '<tr><td colspan="5" class="state">Belum ada data.</td></tr>', true)}`;
    } catch (e) { errorState('revenue', 'Gagal memuat pendapatan: ' + e.message, 'revenue'); }
  }

  onViewClick(ac, (btn) => {
    if (btn.dataset.action === 'retry' && btn.dataset.view === 'revenue') loadRevenue();
  });
  loadRevenue();
  return () => ac.abort();
}
