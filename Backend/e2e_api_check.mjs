/**
 * Pemeriksaan integrasi API Gadaikan tanpa emulator/browser.
 *
 * Jalankan backend lebih dulu:
 *   php artisan serve --host=127.0.0.1 --port=8080
 * Lalu:
 *   node Backend/e2e_api_check.mjs http://127.0.0.1:8080/api
 */

const base = (process.argv[2] || 'http://127.0.0.1:8080/api').replace(/\/+$/, '');
const suffix = Date.now().toString().slice(-7);
const customer = {
  name: 'Pelanggan E2E',
  phone: `08${suffix}`,
  email: `e2e-${suffix}@gadaikan.test`,
  password: 'demo1234',
};
const results = [];

function assert(condition, label, extra = '') {
  if (!condition) {
    throw new Error(`GAGAL: ${label}${extra ? ` (${extra})` : ''}`);
  }
  results.push(`LULUS: ${label}`);
}

async function request(method, path, { token, body, form, expected } = {}) {
  const headers = { Accept: 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;
  let payload;
  if (form) {
    payload = form;
  } else if (body !== undefined) {
    headers['Content-Type'] = 'application/json';
    payload = JSON.stringify(body);
  }
  const response = await fetch(`${base}${path}`, { method, headers, body: payload });
  const text = await response.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch { /* bukan JSON */ }
  if (expected !== undefined) {
    assert(response.status === expected, `${method} ${path} -> ${expected}`, `status ${response.status}: ${text.slice(0, 300)}`);
  }
  return { response, json, text };
}

function note(label) {
  results.push(`LULUS: ${label}`);
}

const pngBytes = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9Zl9sAAAAASUVORK5CYII=',
  'base64',
);

/** Unggah satu dokumen PNG dan kembalikan id-nya. */
async function uploadDocument(token, label) {
  const form = new FormData();
  form.append('file', new Blob([pngBytes], { type: 'image/png' }), 'foto-e2e.png');
  form.append('label', label);
  form.append('is_sensitive', '0');
  const result = await request('POST', '/pawn-applications/documents', {
    token,
    form,
    expected: 201,
  });
  return result.json.id;
}

/** Buat pengajuan baru atas nama customer dan kembalikan id-nya. */
async function submitApplication(token, title) {
  const docId = await uploadDocument(token, `Foto ${title}`);
  const result = await request('POST', '/pawn-applications', {
    token,
    body: {
      category: 'emas',
      item_title: title,
      item_details: { Kadar: '24K', Berat: '5 gram' },
      estimated_value: 6000000,
      preferred_tenor_days: 30,
      documents: [{ id: docId }],
    },
    expected: 201,
  });
  return result.json.id;
}

try {
  // 1. Register nasabah.
  let r = await request('POST', '/register', {
    body: { ...customer, password_confirmation: customer.password, device_name: 'e2e-node' },
    expected: 201,
  });
  const customerToken = r.json.token;
  assert(Boolean(customerToken), 'Register mengembalikan token');
  assert(r.json.user.role === 'customer', 'Register menghasilkan role customer');

  // 2. Login benar/salah.
  r = await request('POST', '/login', { body: { identifier: customer.email, password: 'salah12345' }, expected: 401 });
  assert(true, 'Login password salah ditolak 401');
  r = await request('POST', '/login', { body: { identifier: customer.phone, password: customer.password }, expected: 200 });
  assert(Boolean(r.json.token), 'Login dengan nomor HP mengembalikan token');

  // 3. Profil, kategori, simulasi.
  r = await request('GET', '/me', { token: customerToken, expected: 200 });
  assert(r.json.role === 'customer', 'GET /me mengembalikan profil customer');
  r = await request('GET', '/categories', { token: customerToken, expected: 200 });
  assert(Array.isArray(r.json.data) && r.json.data.length === 3, 'Tiga kategori aktif tersedia');
  assert(r.json.data.every((item) => item.is_demo === false), 'Kategori API tidak berlabel demo');
  r = await request('GET', '/simulation/config', { token: customerToken, expected: 200 });
  assert(r.json.plafon_percentage_by_category?.elektronik === 0.7, 'Konfigurasi simulasi berasal dari backend');
  assert(r.json.is_demo === true, 'Konfigurasi simulasi demo diberi label is_demo');

  // 4. Upload dokumen privat.
  const png = Buffer.from(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9Zl9sAAAAASUVORK5CYII=',
    'base64',
  );
  const form = new FormData();
  form.append('file', new Blob([png], { type: 'image/png' }), 'foto-e2e.png');
  form.append('label', 'Foto Barang E2E');
  form.append('is_sensitive', 'false');
  r = await request('POST', '/pawn-applications/documents', {
    token: customerToken,
    form,
    expected: 201,
  });
  const documentId = r.json.id;
  assert(Boolean(documentId), 'Upload dokumen mengembalikan id');
  assert(!Object.prototype.hasOwnProperty.call(r.json, 'path'), 'Respons upload tidak membocorkan path privat');
  assert(r.json.label === 'Foto Barang E2E', 'Label dokumen dari Flutter tersimpan');

  // 5. Submit pengajuan.
  r = await request('POST', '/pawn-applications', {
    token: customerToken,
    body: {
      category: 'elektronik',
      item_title: 'Laptop E2E',
      item_details: { Merek: 'E2E', 'Kondisi Fisik': 'Baik' },
      estimated_value: 5000000,
      preferred_tenor_days: 30,
      documents: [{ id: documentId }],
    },
    expected: 201,
  });
  const applicationId = r.json.id;
  const applicationCode = r.json.code;
  assert(Boolean(applicationId) && Boolean(applicationCode), 'Submit pengajuan mengembalikan id dan nomor server');
  assert(r.json.status === 'submitted', 'Status awal pengajuan submitted');

  // 6. Pengajuan tampil di akun nasabah.
  r = await request('GET', '/pawn-applications', { token: customerToken, expected: 200 });
  assert(r.json.data?.some((item) => item.code === applicationCode), 'Pengajuan muncul di daftar nasabah');

  // 7. Admin login dan akses.
  r = await request('POST', '/login', {
    body: { identifier: 'admin.demo@gadaikan.test', password: 'demo1234' },
    expected: 200,
  });
  const adminToken = r.json.token;
  assert(Boolean(adminToken), 'Admin dapat login');
  r = await request('GET', '/admin/dashboard', { token: customerToken, expected: 403 });
  assert(true, 'Customer ditolak dari endpoint admin (403)');
  r = await request('GET', '/admin/dashboard', { token: adminToken, expected: 200 });
  assert(r.json.total >= 1, 'Dashboard admin menghitung pengajuan');
  r = await request('GET', `/admin/applications?search=${encodeURIComponent(applicationCode)}`, { token: adminToken, expected: 200 });
  assert(r.json.data?.some((item) => item.code === applicationCode), 'Admin dapat mencari pengajuan');
  assert(r.json.data?.[0]?.applicant?.name === customer.name, 'Admin menerima field applicant dari API');

  // 8. Revisi lalu penaksiran.
  r = await request('POST', `/admin/applications/${applicationId}/request-revision`, {
    token: adminToken,
    body: { reason: 'Mohon tambahkan foto sisi belakang perangkat.' },
    expected: 200,
  });
  assert(r.json.status === 'revision_required', 'Admin dapat meminta revisi');
  r = await request('GET', `/pawn-applications/${applicationId}`, { token: customerToken, expected: 200 });
  assert(r.json.status === 'revision_required', 'Nasabah melihat status revisi');
  assert(r.json.status_history.length >= 2, 'Timeline revisi tersimpan');

  r = await request('POST', `/admin/applications/${applicationId}/assessment`, {
    token: adminToken,
    body: {
      assessed_value: 5000000,
      plafon_percentage: 80,
      approved_principal: 4000000,
      service_fee: 180000,
      tenor_days: 30,
      start_date: new Date().toISOString().slice(0, 10),
      due_date: new Date(Date.now() + 30 * 86400000).toISOString().slice(0, 10),
      customer_note: 'Penawaran E2E siap ditinjau.',
    },
    expected: 200,
  });
  assert(r.json.status === 'approved', 'Penaksiran menyetujui pengajuan');
  r = await request('GET', `/pawn-applications/${applicationId}`, { token: customerToken, expected: 200 });
  assert(Number(r.json.assessment?.approved_principal) === 4000000, 'Nasabah melihat nominal penawaran');
  assert(r.json.status_history.length >= 4, 'Timeline lengkap sampai penawaran');

  // 9. Terima penawaran dan transaksi.
  r = await request('POST', `/pawn-applications/${applicationId}/accept-offer`, { token: customerToken, expected: 200 });
  const transactionId = r.json.id;
  const transactionCode = r.json.code;
  assert(r.json.status === 'active', 'Terima penawaran membuat transaksi aktif');
  assert(String(transactionCode).startsWith('TRX-'), 'Transaksi memakai nomor TRX-');
  r = await request('GET', '/transactions', { token: customerToken, expected: 200 });
  assert(r.json.data?.some((item) => item.code === transactionCode), 'Transaksi muncul di GET /transactions');
  r = await request('GET', `/transactions/${transactionId}`, { token: customerToken, expected: 200 });
  assert(r.json.item_title === 'Laptop E2E', 'Relasi transaksi -> pengajuan -> kategori terbaca');

  // 10. Pembayaran demo.
  r = await request('POST', `/transactions/${transactionId}/demo-payment`, {
    token: customerToken,
    body: { amount: 1000000, method: 'Transfer Bank' },
    expected: 200,
  });
  assert(Number(r.json.paid_amount) === 1000000, 'Pembayaran demo menambah paid_amount');
  assert(r.json.payments?.[0]?.is_demo === true, 'Pembayaran ditandai is_demo');
  assert(r.json.status === 'active', 'Status transaksi tetap aktif setelah pembayaran sebagian');

  // 11. Notifikasi.
  r = await request('GET', '/notifications', { token: customerToken, expected: 200 });
  assert(Array.isArray(r.json.data) && r.json.data.length > 0, 'Notifikasi nasabah tersedia');
  await request('POST', '/notifications/read-all', { token: customerToken, expected: 200 });
  r = await request('GET', '/notifications', { token: customerToken, expected: 200 });
  assert(r.json.data.every((item) => item.is_read === true), 'Semua notifikasi dapat ditandai dibaca');

  // 12. Review, keputusan admin, dan tolak penawaran (cabang alur lain).
  const reviewId = await submitApplication(customerToken, 'Cincin E2E Review');
  r = await request('POST', `/admin/applications/${reviewId}/review`, { token: adminToken, expected: 200 });
  assert(r.json.status === 'under_review', 'Admin dapat memulai review (under_review)');
  r = await request('POST', `/admin/applications/${reviewId}/decision`, {
    token: adminToken,
    body: { decision: 'rejected', reason: 'Dokumen kepemilikan belum lengkap.' },
    expected: 200,
  });
  assert(r.json.status === 'rejected', 'Keputusan admin menolak pengajuan tercatat');
  r = await request('GET', `/pawn-applications/${reviewId}`, { token: customerToken, expected: 200 });
  assert(r.json.status === 'rejected', 'Nasabah melihat status ditolak');
  assert(
    r.json.status_history.some((item) => item.status === 'rejected'),
    'Timeline memuat status ditolak',
  );

  const declineId = await submitApplication(customerToken, 'Gelang E2E Tolak');
  await request('POST', `/admin/applications/${declineId}/decision`, {
    token: adminToken,
    body: { decision: 'approved' },
    expected: 422,
  });
  assert(true, 'Approve tanpa penaksiran ditolak 422');
  r = await request('POST', `/admin/applications/${declineId}/assessment`, {
    token: adminToken,
    body: {
      assessed_value: 6000000,
      plafon_percentage: 85,
      approved_principal: 5100000,
      service_fee: 200000,
      tenor_days: 30,
      start_date: new Date().toISOString().slice(0, 10),
      due_date: new Date(Date.now() + 30 * 86400000).toISOString().slice(0, 10),
      customer_note: 'Penawaran kedua untuk uji tolak.',
    },
    expected: 200,
  });
  assert(r.json.status === 'approved', 'Penaksiran pengajuan kedua disetujui');
  r = await request('POST', `/pawn-applications/${declineId}/decline-offer`, {
    token: customerToken,
    expected: 200,
  });
  assert(r.json.status === 'offer_declined', 'Nasabah dapat menolak penawaran');
  r = await request('GET', `/transactions`, { token: customerToken, expected: 200 });
  assert(
    !r.json.data?.some((item) => item.code.startsWith('TRX-') && item.pawn_application_id === declineId),
    'Penawaran ditolak tidak membuat transaksi',
  );

  // 13. Isolasi antar akun dan dokumen privat.
  const otherEmail = `lain-${suffix}@gadaikan.test`;
  const otherPhone = `09${suffix}`;
  r = await request('POST', '/register', {
    body: { name: 'Pengguna Lain', phone: otherPhone, email: otherEmail, password: customer.password, password_confirmation: customer.password },
    expected: 201,
  });
  const otherToken = r.json.token;
  await request('GET', `/pawn-applications/${applicationId}`, { token: otherToken, expected: 404 });
  assert(true, 'Akun lain tidak dapat membaca pengajuan (404)');

  await request('GET', `/admin/applications/${applicationId}/documents/${documentId}`, { token: customerToken, expected: 403 });
  assert(true, 'Customer tidak dapat mengunduh dokumen privat admin (403)');
  const doc = await fetch(`${base}/admin/applications/${applicationId}/documents/${documentId}`, {
    headers: { Authorization: `Bearer ${adminToken}` },
  });
  const docBytes = await doc.arrayBuffer();
  assert(doc.status === 200 && docBytes.byteLength > 0, 'Admin dapat mengunduh dokumen privat');
  assert(String(doc.headers.get('content-disposition') || '').includes('attachment'), 'Dokumen privat dikirim sebagai attachment');
  await request('GET', `/documents/${documentId}`, { expected: 404 });
  assert(true, 'Tidak ada endpoint dokumen publik (404)');

  // 14. Logout menghapus token.
  await request('POST', '/logout', { token: customerToken, expected: 200 });
  await request('GET', '/me', { token: customerToken, expected: 401 });
  assert(true, 'Logout menghapus token akses');

  console.log(results.join('\n'));
  console.log(`\nRINGKASAN: ${results.length} pemeriksaan lulus.`);
} catch (error) {
  console.error(results.join('\n'));
  console.error(`\n${error.stack || error.message}`);
  process.exit(1);
}
