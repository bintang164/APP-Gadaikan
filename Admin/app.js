'use strict';

const $ = (id) => document.getElementById(id);
const escapeHtml = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[c]);

const DEMO = {
  stats: {
    total: 3, submitted: 1, under_review: 1, approved: 1, rejected: 0, active_transactions: 1,
  },
  applications: [
    {
      id: 'demo-1', code: 'GDK-DEMO-0001', customer_name: 'Nasabah Demo',
      category: 'elektronik', status: 'submitted', created_at: '2026-11-25T09:00:00',
      item_title: 'Laptop Demo', item_details: { 'Merek': 'Contoh', 'Model': 'Demo' },
      admin_note: '',
      documents: [{ id: 'd1', label: 'Foto Depan' }],
      status_history: [{ status: 'submitted', title: 'Dikirim', note: 'Data diterima.', timestamp: '2026-11-25T09:00:00' }],
    },
    {
      id: 'demo-2', code: 'GDK-DEMO-0002', customer_name: 'Nasabah Demo',
      category: 'emas', status: 'under_review', created_at: '2026-11-24T10:00:00',
      item_title: 'Cincin Emas Demo', item_details: { 'Berat': '5 gram' },
      admin_note: 'Menunggu pemeriksaan fisik (contoh).',
      documents: [{ id: 'd2', label: 'Foto Emas' }],
      status_history: [
        { status: 'submitted', title: 'Dikirim', note: 'Data diterima.', timestamp: '2026-11-24T10:00:00' },
        { status: 'under_review', title: 'Ditinjau', note: 'Dalam pemeriksaan.', timestamp: '2026-11-24T13:00:00' },
      ],
    },
  ],
};

const state = {
  mode: 'demo',
  base: '',
  token: sessionStorage.getItem('gadaikan_admin_token') || '',
  actor: '',
  page: 1,
  perPage: 10,
  detail: null,
  objectUrls: [],
};

function setConfig() {
  localStorage.setItem('gadaikan_admin_base', $('baseUrl').value.trim());
  localStorage.setItem('gadaikan_admin_mode', $('modeSelect').value);
}

function loadConfig() {
  $('baseUrl').value = localStorage.getItem('gadaikan_admin_base') || defaultBase();
  $('modeSelect').value = localStorage.getItem('gadaikan_admin_mode') || 'api';
  state.base = normalizeBase($('baseUrl').value);
  state.mode = $('modeSelect').value;
}

function defaultBase() {
  const rawHost = location.hostname;
  const host = !rawHost || rawHost === 'localhost' ? '127.0.0.1' : rawHost;
  const scheme = location.protocol === 'https:' ? 'https' : 'http';
  return `${scheme}://${host}:8000/api`;
}

function normalizeBase(raw) {
  let value = String(raw || '').trim();
  if (!value) return '';
  if (!/^https?:\/\//i.test(value)) value = `http://${value}`;
  value = value.replace(/\/+$/, '');
  if (!/\/api$/i.test(value)) value += '/api';
  return value;
}

function toast(message) {
  const el = $('toast');
  el.textContent = message;
  el.hidden = false;
  window.clearTimeout(toast.timer);
  toast.timer = window.setTimeout(() => { el.hidden = true; }, 4000);
}

async function api(path, options = {}) {
  if (!state.base) {
    throw new Error('Isi API base URL terlebih dahulu, misalnya http://127.0.0.1:8000/api.');
  }
  const headers = { Accept: 'application/json', ...(options.headers || {}) };
  if (state.token) headers.Authorization = `Bearer ${state.token}`;
  if (options.body && !(options.body instanceof FormData)) {
    headers['Content-Type'] = 'application/json';
    options.body = JSON.stringify(options.body);
  }
  let response;
  try {
    response = await fetch(`${state.base}${path}`, { ...options, headers });
  } catch (_) {
    throw new Error(
      `Tidak dapat terhubung ke ${state.base}. Pastikan server Laravel berjalan.`,
    );
  }
  const contentType = response.headers.get('content-type') || '';
  let payload = null;
  if (contentType.includes('application/json')) {
    try { payload = await response.json(); } catch (_) { /* respons kosong */ }
  } else {
    try { await response.text(); } catch (_) { /* abaikan */ }
  }
  if (!response.ok) {
    if (!payload) {
      throw new Error(
        `Request gagal (${response.status}). Periksa API base URL (harus `
        + 'mengarah ke /api) dan pastikan server Laravel berjalan.',
      );
    }
    throw new Error(payload?.message || `Request gagal (${response.status}).`);
  }
  return payload;
}

function isAdmin(user) {
  if (!user) return false;
  const role = String(user.role || '').toLowerCase();
  const roles = Array.isArray(user.roles) ? user.roles.map((r) => String(r).toLowerCase()) : [];
  return role === 'admin' || roles.includes('admin');
}

function applyMode() {
  const demo = state.mode === 'demo';
  $('modeLabel').textContent = demo ? 'Mode demo' : 'Laravel API';
  $('loginCard').hidden = demo || Boolean(state.token);
  $('logoutBtn').hidden = demo || !state.token;
  $('actorLabel').textContent = state.actor || '';
  $('dashboardNote').textContent = demo
    ? 'Data contoh. Aksi admin nonaktif sampai backend terhubung.'
    : 'Data dan perubahan status berasal dari Laravel. Transisi divalidasi backend.';
}

async function login() {
  const base = normalizeBase($('baseUrl').value);
  if (base) {
    $('baseUrl').value = base;
    state.base = base;
    setConfig();
  }
  $('loginMessage').textContent = 'Memeriksa...';
  try {
    const result = await api('/login', {
      method: 'POST',
      body: {
        identifier: $('adminIdentifier').value.trim(),
        password: $('adminPassword').value.trim(),
      },
    });
    state.token = result.token || result.access_token || '';
    if (!state.token) throw new Error('Server tidak mengembalikan token.');
    sessionStorage.setItem('gadaikan_admin_token', state.token);
    const me = await api('/me');
    const user = me.user || me;
    if (!isAdmin(user)) {
      state.token = '';
      sessionStorage.removeItem('gadaikan_admin_token');
      throw new Error('Akun ini bukan admin. Akses ditolak.');
    }
    state.actor = user.name || user.email || 'Admin';
    applyMode();
    await loadAll();
    toast(`Selamat datang, ${state.actor}.`);
  } catch (error) {
    $('loginMessage').textContent = error.message;
  }
}

function fillDemoLogin() {
  $('modeSelect').value = 'api';
  state.mode = 'api';
  if (!normalizeBase($('baseUrl').value)) {
    $('baseUrl').value = defaultBase();
  }
  state.base = normalizeBase($('baseUrl').value);
  $('baseUrl').value = state.base;
  setConfig();
  $('adminIdentifier').value = 'admin.demo@gadaikan.test';
  $('adminPassword').value = 'demo1234';
  applyMode();
  login();
}

function logout() {
  state.token = '';
  state.actor = '';
  sessionStorage.removeItem('gadaikan_admin_token');
  applyMode();
  loadAll();
}

const STAT_KEYS = [
  ['total', 'Total pengajuan'],
  ['submitted', 'Menunggu pemeriksaan'],
  ['under_review', 'Sedang diproses'],
  ['approved', 'Disetujui'],
  ['rejected', 'Ditolak'],
  ['active_transactions', 'Transaksi aktif'],
];

async function loadDashboard() {
  let stats = DEMO.stats;
  if (!isDemo()) {
    try {
      const data = await api('/admin/dashboard');
      stats = data.data || data.stats || data || {};
    } catch (error) {
      $('dashboardNote').textContent = `Gagal memuat ringkasan: ${error.message}`;
      stats = {};
    }
  }
  $('stats').innerHTML = STAT_KEYS.map(([key, label]) =>
    `<div class="stat"><strong>${escapeHtml(stats[key] ?? '—')}</strong><span>${label}</span></div>`
  ).join('');
}

const isDemo = () => state.mode === 'demo';

function filteredDemo() {
  const search = $('searchInput').value.trim().toLowerCase();
  const status = $('statusFilter').value;
  const category = $('categoryFilter').value;
  return DEMO.applications.filter((app) => {
    if (status && app.status !== status) return false;
    if (category && app.category !== category) return false;
    if (search && !`${app.code} ${app.customer_name || app.applicant?.name || app.user?.name || ''}`.toLowerCase().includes(search)) return false;
    return true;
  });
}

async function loadApplications() {
  let items = [];
  let total = 0;
  if (isDemo()) {
    const filtered = filteredDemo();
    total = filtered.length;
    items = filtered.slice((state.page - 1) * state.perPage, state.page * state.perPage);
  } else {
    try {
      const query = new URLSearchParams({
        search: $('searchInput').value.trim(),
        status: $('statusFilter').value,
        category: $('categoryFilter').value,
        page: String(state.page),
        per_page: String(state.perPage),
      });
      const data = await api(`/admin/applications?${query}`);
      items = Array.isArray(data) ? data : (data.data || []);
      const meta = data.meta || data.pagination || {};
      total = meta.total ?? items.length;
    } catch (error) {
      $('listMeta').textContent = error.message;
      items = [];
    }
  }
  $('listMeta').textContent = `${total} pengajuan ditemukan`;
  $('pageLabel').textContent = `Halaman ${state.page}`;
  $('applicationsBody').innerHTML = items.length
    ? items.map((app) => `
        <tr>
          <td>${escapeHtml(app.code)}</td>
          <td>${escapeHtml(app.customer_name || app.applicant?.name || app.user?.name || '-')}</td>
          <td>${escapeHtml(app.category)}</td>
          <td><span class="badge ${escapeHtml(app.status)}">${escapeHtml(statusLabel(app.status))}</span></td>
          <td>${escapeHtml(String(app.created_at || '').slice(0, 10))}</td>
          <td><button class="btn small" data-detail="${escapeHtml(app.id)}">Detail</button></td>
        </tr>`).join('')
    : '<tr><td colspan="6" class="muted">Tidak ada pengajuan sesuai filter.</td></tr>';

  $('applicationsBody').querySelectorAll('[data-detail]').forEach((button) => {
    button.addEventListener('click', () => openDetail(button.dataset.detail));
  });
}

function statusLabel(status) {
  const labels = {
    submitted: 'Menunggu', under_review: 'Diproses', revision_required: 'Perlu Perbaikan',
    approved: 'Disetujui', rejected: 'Ditolak', offer_accepted: 'Penawaran Diterima',
    offer_declined: 'Penawaran Ditolak', cancelled: 'Dibatalkan',
  };
  return labels[status] || status || '-';
}

async function loadAll() {
  applyMode();
  if (state.mode !== 'demo' && !state.token) {
    $('stats').innerHTML = '';
    $('applicationsBody').innerHTML = '';
    $('listMeta').textContent = 'Masuk sebagai admin untuk memuat data.';
    $('pageLabel').textContent = 'Halaman 1';
    return;
  }
  await Promise.all([loadDashboard(), loadApplications()]);
}

function clearObjectUrls() {
  state.objectUrls.forEach((url) => URL.revokeObjectURL(url));
  state.objectUrls = [];
}

async function openDetail(id) {
  let app;
  if (isDemo()) {
    app = DEMO.applications.find((item) => item.id === id) || null;
  } else {
    try {
      const data = await api(`/admin/applications/${encodeURIComponent(id)}?include=status_history`);
      app = data.application || data.data || data;
    } catch (error) {
      toast(error.message);
      return;
    }
  }
  if (!app) { toast('Detail tidak ditemukan.'); return; }
  state.detail = app;
  $('detailTitle').textContent = `Detail ${app.code || ''}`.trim();
  $('detailBody').innerHTML = renderDetail(app);
  $('detailOverlay').hidden = false;
  bindDetailEvents();
}

function renderDetail(app) {
  const customer = app.applicant || app.user || {};
  const details = app.item_details || {};
  const docs = app.documents || [];
  const history = app.status_history || [];
  const disabled = isDemo() ? 'disabled title="Hubungkan backend untuk memproses"' : '';

  return `
    <div class="detail-grid">
      <div><span>Nomor</span><strong>${escapeHtml(app.code)}</strong></div>
      <div><span>Status</span><strong>${escapeHtml(statusLabel(app.status))}</strong></div>
      <div><span>Kategori</span><strong>${escapeHtml(app.category)}</strong></div>
      <div><span>Tanggal</span><strong>${escapeHtml(String(app.created_at || '').slice(0, 10))}</strong></div>
      <div><span>Nasabah</span><strong>${escapeHtml(customer.name || app.customer_name || '-')}</strong></div>
      <div><span>Kontak</span><strong>${escapeHtml(customer.phone || '-')} ${escapeHtml(customer.email || '')}</strong></div>
    </div>
    <h3>Data Barang</h3>
    <div class="detail-grid">${Object.entries(details).map(([k, v]) =>
      `<div><span>${escapeHtml(k)}</span><strong>${escapeHtml(v)}</strong></div>`).join('') || '<div><span>Tidak ada data</span></div>'}</div>
    <h3>Dokumen (akses terotorisasi)</h3>
    <p class="hint">Berkas privat tidak memiliki URL publik. Preview ditampilkan lewat endpoint dengan Bearer token.</p>
    ${docs.map((doc) => `<div class="doc">
      <span>${escapeHtml(doc.label || 'Berkas')}${doc.is_sensitive ? ' (sensitif)' : ''}</span>
      <button class="btn small" data-doc="${escapeHtml(doc.id)}" ${disabled}>Lihat</button>
    </div>`).join('') || '<p class="muted">Belum ada berkas.</p>'}
    <div id="docViewer"></div>
    <h3>Riwayat Status</h3>
    <ul class="timeline">${history.map((item) => `<li>
      <strong>${escapeHtml(item.title || statusLabel(item.status))}</strong>
      <small>${escapeHtml(item.note || '')} • ${escapeHtml(String(item.timestamp || '').slice(0, 16))}</small>
    </li>`).join('') || '<li><small>Belum ada riwayat</small></li>'}</ul>
    <h3>Catatan Internal</h3>
    <textarea id="internalNote" placeholder="Catatan internal (hanya admin)">${escapeHtml(app.admin_note || '')}</textarea>
    <label style="margin-top:10px"><span>Alasan (wajib untuk revisi/tolak)</span><textarea id="actionReason" placeholder="Alasan yang dipakai untuk nasabah"></textarea></label>
    <div class="actions">
      <button class="btn" data-action="revision" ${disabled}>Minta Revisi</button>
      <button class="btn" data-action="review" ${disabled}>Proses Pemeriksaan</button>
      <button class="btn" data-action="assessment" ${disabled}>Input Penaksiran</button>
      <button class="btn primary" data-action="approve" ${disabled}>Setujui Penawaran</button>
      <button class="btn danger" data-action="reject" ${disabled}>Tolak</button>
    </div>
    <div id="assessmentForm" hidden style="margin-top:14px;border-top:1px solid var(--border);padding-top:14px">
      <h3>Form Penaksiran (Backend yang menyimpan)</h3>
      <div class="detail-grid">
        <label><span>Nilai taksiran barang (Rp)</span><input id="assessedValue" type="number" min="0" step="1000" /></label>
        <label><span>Persentase plafon (%)</span><input id="plafonPercent" type="number" min="0" max="100" step="1" value="80" /></label>
        <label><span>Nominal pinjaman disetujui (Rp)</span><input id="approvedPrincipal" type="number" min="0" step="1000" /></label>
        <label><span>Tenor (hari)</span><input id="tenorDays" type="number" min="1" step="1" value="30" /></label>
        <label><span>Biaya layanan (Rp)</span><input id="serviceFee" type="number" min="0" step="1000" /></label>
        <label><span>Tanggal mulai</span><input id="startDate" type="date" /></label>
        <label><span>Tanggal jatuh tempo</span><input id="dueDate" type="date" /></label>
      </div>
      <label style="margin-top:10px"><span>Catatan untuk nasabah</span><textarea id="customerNote" placeholder="Ringkasan penaksiran yang boleh dilihat nasabah"></textarea></label>
      <p class="hint">Tarif dan persentase di form ini bukan tarif resmi bila belum ditetapkan kebijakan bisnis. Backend mencatat actor dan timestamp.</p>
      <div class="row"><button id="saveAssessment" class="btn primary" ${disabled}>Simpan Penaksiran</button></div>
    </div>
    <p class="hint">Setiap perubahan status dicatat di backend beserta aktor. Panel ini tidak mengubah status secara lokal.</p>
  `;
}

function bindDetailEvents() {
  $('detailBody').querySelectorAll('[data-doc]').forEach((button) => {
    button.addEventListener('click', () => viewDocument(button.dataset.doc));
  });
  $('detailBody').querySelectorAll('[data-action]').forEach((button) => {
    button.addEventListener('click', () => {
      if (button.dataset.action === 'assessment') {
        const form = $('assessmentForm');
        form.hidden = !form.hidden;
        return;
      }
      performAction(button.dataset.action);
    });
  });
  const saveButton = $('saveAssessment');
  if (saveButton) saveButton.addEventListener('click', performAssessment);

  const assessed = $('assessedValue');
  const percent = $('plafonPercent');
  const approved = $('approvedPrincipal');
  if (assessed && percent && approved) {
    const recalc = () => {
      const value = (Number(assessed.value) || 0) * (Number(percent.value) || 0) / 100;
      approved.value = String(Math.round(value));
    };
    assessed.addEventListener('input', recalc);
    percent.addEventListener('input', recalc);
    if (!$('startDate').value) $('startDate').value = new Date().toISOString().slice(0, 10);
    if (!$('dueDate').value) {
      const due = new Date();
      due.setDate(due.getDate() + (Number($('tenorDays').value) || 30));
      $('dueDate').value = due.toISOString().slice(0, 10);
    }
  }
}

async function viewDocument(docId) {
  try {
    if (!state.base) throw new Error('API base URL belum diisi.');
    const response = await fetch(
      `${state.base}/admin/applications/${encodeURIComponent(state.detail.id)}/documents/${encodeURIComponent(docId)}`,
      { headers: { Authorization: `Bearer ${state.token}` } },
    );
    if (!response.ok) throw new Error('Akses dokumen ditolak.');
    const blob = await response.blob();
    const url = URL.createObjectURL(blob);
    state.objectUrls.push(url);
    const viewer = $('docViewer');
    viewer.innerHTML = blob.type.startsWith('image/')
      ? `<img src="${url}" alt="Pratinjau dokumen" style="max-width:100%;border-radius:10px" />`
      : `<iframe src="${url}" title="Pratinjau dokumen" style="width:100%;height:420px;border:1px solid var(--border);border-radius:10px"></iframe>`;
  } catch (error) {
    toast(error.message);
  }
}

const ACTIONS = {
  revision: { path: 'request-revision', method: 'POST', needsReason: true, label: 'Permintaan revisi dikirim.' },
  review: { path: 'review', method: 'POST', needsReason: false, label: 'Pemeriksaan diproses.' },
  approve: { path: 'decision', method: 'POST', needsReason: false, label: 'Penawaran disetujui.' },
  reject: { path: 'decision', method: 'POST', needsReason: true, label: 'Pengajuan ditolak.' },
};

async function performAction(type) {
  const action = ACTIONS[type];
  const reason = $('actionReason').value.trim();
  if (action.needsReason && !reason) {
    toast('Alasan wajib diisi untuk revisi/penolakan.');
    return;
  }
  const body = {
    action: type,
    internal_note: $('internalNote').value.trim(),
  };
  if (type === 'revision') body.reason = reason;
  if (type === 'approve') body.decision = 'approved';
  if (type === 'reject') { body.decision = 'rejected'; body.reason = reason; }

  try {
    await api(`/admin/applications/${encodeURIComponent(state.detail.id)}/${action.path}`, {
      method: action.method,
      body,
    });
    toast(action.label);
    await loadAll();
    await openDetail(state.detail.id);
  } catch (error) {
    toast(error.message);
  }
}

async function performAssessment() {
  const assessed = Number($('assessedValue').value);
  const percent = Number($('plafonPercent').value);
  const principal = Number($('approvedPrincipal').value);
  const tenor = Number($('tenorDays').value);
  const fee = Number($('serviceFee').value);
  const start = $('startDate').value;
  const due = $('dueDate').value;

  if (!Number.isFinite(assessed) || assessed < 0 ||
      !Number.isFinite(principal) || principal < 0 ||
      !Number.isFinite(fee) || fee < 0 ||
      !Number.isFinite(tenor) || tenor < 1) {
    toast('Nominal tidak boleh negatif dan tenor minimal 1 hari.');
    return;
  }
  if (percent < 0 || percent > 100) { toast('Persentase plafon 0–100.'); return; }
  if (principal > assessed && assessed > 0) {
    toast('Nominal pinjaman tidak boleh melebihi nilai taksiran.');
    return;
  }
  if (!start || !due || due < start) {
    toast('Tanggal mulai dan jatuh tempo harus valid.');
    return;
  }

  try {
    await api(`/admin/applications/${encodeURIComponent(state.detail.id)}/assessment`, {
      method: 'POST',
      body: {
        assessed_value: assessed,
        plafon_percentage: percent,
        approved_principal: principal,
        tenor_days: tenor,
        service_fee: fee,
        start_date: start,
        due_date: due,
        customer_note: $('customerNote').value.trim(),
        internal_note: $('internalNote').value.trim(),
      },
    });
    toast('Penaksiran tersimpan di backend.');
    await loadAll();
    await openDetail(state.detail.id);
  } catch (error) {
    toast(error.message);
  }
}

function bindEvents() {
  $('baseUrl').addEventListener('change', () => {
    $('baseUrl').value = normalizeBase($('baseUrl').value);
    setConfig();
    state.base = $('baseUrl').value;
    loadAll();
  });
  $('modeSelect').addEventListener('change', () => { setConfig(); state.mode = $('modeSelect').value; state.page = 1; loadAll(); });
  $('loginBtn').addEventListener('click', login);
  $('demoLoginBtn').addEventListener('click', fillDemoLogin);
  $('logoutBtn').addEventListener('click', logout);
  $('refreshBtn').addEventListener('click', loadAll);
  $('searchInput').addEventListener('input', () => { state.page = 1; loadApplications(); });
  $('statusFilter').addEventListener('change', () => { state.page = 1; loadApplications(); });
  $('categoryFilter').addEventListener('change', () => { state.page = 1; loadApplications(); });
  $('prevPage').addEventListener('click', () => { if (state.page > 1) { state.page -= 1; loadApplications(); } });
  $('nextPage').addEventListener('click', () => { state.page += 1; loadApplications(); });
  $('closeDetail').addEventListener('click', () => {
    $('detailOverlay').hidden = true;
    state.detail = null;
    clearObjectUrls();
  });
}

loadConfig();
bindEvents();
loadAll();
