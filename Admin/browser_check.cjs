/**
 * Uji panel admin di browser sungguhan (Chrome headless via Playwright).
 *
 * Prasyarat:
 *   1. Backend berjalan:        php artisan serve --host=127.0.0.1 --port=8080
 *   2. Panel admin disajikan:   php -S 127.0.0.1:8081 -t Admin
 *   3. Playwright terpasang, misalnya:
 *        npm install --prefix "%TEMP%\pw" playwright@1.65.2
 *        set PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
 *
 * Jalankan:
 *   node Admin/browser_check.cjs
 *   (opsional) set ADMIN_URL / API_URL / CHROME_PATH lebih dulu.
 */

const path = require('path');
const { chromium } = require(
  process.env.PLAYWRIGHT_MODULE || path.join(process.env.TEMP || '.', 'pw', 'node_modules', 'playwright'),
);

const adminUrl = process.env.ADMIN_URL || 'http://127.0.0.1:8081/';
const apiUrl = process.env.API_URL || 'http://127.0.0.1:8080/api';
const chromePath =
  process.env.CHROME_PATH || 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';

function ok(condition, label) {
  if (!condition) throw new Error('GAGAL: ' + label);
  console.log('LULUS: ' + label);
}

(async () => {
  const suffix = Date.now().toString().slice(-7);
  const customer = {
    name: 'Nasabah Browser',
    phone: '08' + suffix,
    email: `browser-${suffix}@gadaikan.test`,
    password: 'demo1234',
  };
  const register = await fetch(apiUrl + '/register', {
    method: 'POST',
    headers: { Accept: 'application/json', 'Content-Type': 'application/json' },
    body: JSON.stringify({
      ...customer,
      password_confirmation: customer.password,
      device_name: 'browser-check',
    }),
  });
  ok(register.status === 201, 'Akun customer browser dibuat untuk uji role');

  const browser = await chromium.launch({
    executablePath: chromePath,
    headless: true,
    args: ['--no-sandbox'],
  });
  const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
  const errors = [];
  page.on('pageerror', (error) => errors.push(String(error)));
  page.on('console', (message) => {
    // 401/404 saat login/logout adalah respons yang memang diuji, bukan
    // exception JavaScript. Hanya kumpulkan error aplikasi yang lain.
    if (message.type() === 'error' && !message.text().includes('Failed to load resource')) {
      errors.push(message.text());
    }
  });

  await page.goto(adminUrl, { waitUntil: 'networkidle' });
  ok((await page.title()).includes('Gadaikan'), 'Panel admin terbuka di browser');

  await page.fill('#baseUrl', apiUrl);
  await page.selectOption('#modeSelect', 'api');
  await page.waitForTimeout(300);
  ok(await page.isVisible('#loginCard'), 'Form login admin tampil pada mode Laravel API');

  await page.fill('#adminIdentifier', 'admin.demo@gadaikan.test');
  await page.fill('#adminPassword', 'demo1234');
  // Tunggu respons API daftar pengajuan, bukan sekadar baris demo yang
  // masih tampil sesaat setelah login.
  const listResponse = page.waitForResponse(
    (response) => response.url().includes('/admin/applications') && response.status() === 200,
    { timeout: 15000 },
  );
  await page.click('#loginBtn');
  await page.waitForFunction(
    () => (document.querySelector('#actorLabel')?.textContent || '').trim().length > 0,
    null,
    { timeout: 15000 },
  );
  ok((await page.textContent('#actorLabel')).includes('Admin Demo'), 'Login admin berhasil dan aktor ditampilkan');

  await listResponse;
  await page.waitForFunction(
    () => {
      const body = document.querySelector('#applicationsBody');
      return (
        document.querySelectorAll('#applicationsBody tr').length > 0 &&
        /GDK-\d{4}-\d{4}/.test(body?.textContent || '')
      );
    },
    null,
    { timeout: 15000 },
  );
  const bodyText = await page.textContent('#applicationsBody');
  ok(bodyText.includes('GDK-'), 'Daftar pengajuan dari API tampil');
  ok(bodyText.includes('Nasabah Browser') || bodyText.includes('Pelanggan E2E'), 'Nama nasabah (field applicant) tampil di tabel');

  await page.click('#applicationsBody [data-detail]');
  await page.waitForSelector('#detailOverlay:not([hidden])', { timeout: 10000 });
  const detailText = await page.textContent('#detailBody');
  ok(detailText.includes('Nasabah') || detailText.includes('Pelanggan'), 'Detail pengajuan menampilkan nasabah');

  const docButton = page.locator('#detailBody [data-doc]').first();
  ok((await docButton.count()) > 0, 'Dokumen privat tampil di detail');
  await docButton.click();
  await page.waitForSelector('#docViewer img, #docViewer iframe', { timeout: 15000 });
  const imageLoaded = await page.evaluate(() => {
    const img = document.querySelector('#docViewer img');
    if (!img) return true; // iframe PDF juga sah
    return img.complete && img.naturalWidth > 0;
  });
  ok(imageLoaded, 'Preview/download dokumen privat berhasil dengan Bearer token');

  await page.click('#closeDetail');
  await page.click('#logoutBtn');
  await page.waitForSelector('#loginCard:not([hidden])', { timeout: 10000 });

  await page.fill('#adminIdentifier', customer.email);
  await page.fill('#adminPassword', customer.password);
  await page.click('#loginBtn');
  await page.waitForFunction(
    () => (document.querySelector('#loginMessage')?.textContent || '').includes('bukan admin'),
    null,
    { timeout: 15000 },
  );
  ok(true, 'Login customer ditolak panel admin (middleware role/UI)');

  ok(errors.length === 0, 'Tidak ada error JavaScript di panel admin', errors.join(' | '));

  await browser.close();
  console.log('\nRINGKASAN: panel admin teruji di browser dengan backend berjalan.');
})().catch((error) => {
  console.error(error.stack || error.message);
  process.exit(1);
});
