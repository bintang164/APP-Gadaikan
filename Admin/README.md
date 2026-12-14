# Gadaikan — Panel Admin (Web Terpisah)

Panel admin sengaja dibuat **terpisah** dari aplikasi Flutter nasabah dan
tidak ditambahkan ke bottom navigation nasabah. Ini aplikasi web statis
(HTML/CSS/JS) tanpa build step: buka `index.html` lewat static server.

## Menjalankan

```powershell
cd "C:\Users\fauzanbintang\Downloads\Project Akhir APP Mobile\Admin"
python -m http.server 8080
```

Buka `http://localhost:8080`.

## Konfigurasi

- Isi **API base URL**, misalnya `http://127.0.0.1:8000/api`.
  Jika diisi tanpa `/api`, panel menambahkan otomatis.
- Login memakai **email admin**, contoh akun demo:
  `admin.demo@gadaikan.test` / `demo1234`. Tombol
  **Isi akun admin demo** mengisi kolom sekaligus masuk.
- Pilih mode:
  - **Demo**: memakai data contoh berlabel; tombol aksi dinonaktifkan dan
    tidak ada klaim perubahan tersimpan di server.
  - **Laravel API**: login dengan akun admin, token disimpan di
    `sessionStorage`, dan peran diverifikasi lewat `GET /api/me`.

Tidak ada URL produksi yang di-hard-code.

## Fitur

- Ringkasan: total pengajuan, menunggu, diproses, disetujui, ditolak,
  transaksi aktif (`GET /api/admin/dashboard`).
- Daftar pengajuan: pencarian nomor/nama, filter status & kategori,
  pagination (`GET /api/admin/applications`).
- Detail admin: data nasabah sesuai hak akses, data barang, dokumen privat
  via endpoint terotorisasi, catatan internal, riwayat status.
- Penaksiran: nilai taksiran, persentase plafon, nominal disetujui, tenor,
  biaya, tanggal mulai/jatuh tempo, dan catatan nasabah. Validasi nominal
  tidak negatif, konsisten, dan tanggal tertib. Backend menyimpan actor &
  timestamp; tarif tidak disebut resmi bila belum ada kebijakan.
- Aksi: minta revisi, proses pemeriksaan, setujui, tolak. Alasan wajib
  diisi untuk revisi dan penolakan.

## Endpoint yang dipakai

Semua endpoint admin mengirim header `Authorization: Bearer <token>` dan
wajib dilindungi middleware peran di Laravel:

- `POST /api/login`, `GET /api/me`
- `GET /api/admin/dashboard`
- `GET /api/admin/applications`
- `GET /api/admin/applications/{id}?include=status_history`
- `GET /api/admin/applications/{id}/documents/{docId}` (privat)
- `POST /api/admin/applications/{id}/assessment`
  `{assessed_value, plafon_percentage, approved_principal, tenor_days, service_fee, start_date, due_date, customer_note, internal_note}`
- `POST /api/admin/applications/{id}/request-revision` `{reason, internal_note}`
- `POST /api/admin/applications/{id}/review`
- `POST /api/admin/applications/{id}/decision`
  `{decision: approved|rejected, reason?, internal_note}`

Panel **tidak** mengubah status secara lokal. Setelah aksi berhasil, detail
dan daftar dimuat ulang dari server. Backend bertugas memvalidasi transisi,
mencatat aktor, dan menyimpan alasan.

## Keamanan

- Token hanya di `sessionStorage`, dikirim sebagai Bearer.
- Tidak ada URL file publik yang ditampilkan; dokumen diambil sebagai blob
  dan pratinjau dibuat dengan `URL.createObjectURL`, lalu dicabut saat tutup.
- Peran admin diperiksa sebelum dashboard dapat dipakai.

## Pengujian di browser

Sudah diuji dengan Chrome headless (Playwright) terhadap backend Laravel yang
berjalan: login admin, daftar pengajuan, detail nasabah, preview dokumen
privat via Bearer token, penolakan login customer, dan tidak ada error JS.

```powershell
# terminal 1: backend
cd Backend
php -S 127.0.0.1:8080 -t public

# terminal 2: panel admin
cd Admin
php -S 127.0.0.1:8081 -t .

# terminal 3: uji otomatis
npm install --prefix "%TEMP%\pw" playwright@1.65.2
set PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
node Admin\browser_check.cjs
```

> Endpoint di atas sudah diverifikasi berjalan pada 9 Desember 2026. Rincian
> hasil ada di `../Backend/E2E_TESTING.md`.
