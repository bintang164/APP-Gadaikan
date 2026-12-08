# Integrasi End-to-End Flutter ↔ Laravel

Dokumen ini adalah runbook **dan** catatan hasil pengujian. Bagian ini sudah
dijalankan pada 9 Desember 2026 di mesin lokal dengan PHP 8.3.37 (portable),
Composer, SQLite, Node.js 26, dan Chrome headless. Android emulator tidak
tersedia, sehingga bagian UI Flutter diverifikasi lewat widget test, bukan
perangkat fisik.

## Lingkungan pengujian

| Komponen | Nilai |
|----------|-------|
| PHP | 8.3.37 NTS (`%LOCALAPPDATA%\Programs\php83`) |
| Composer | terpasang, `composer install` sukses |
| Database | SQLite `Backend/database/database.sqlite` |
| Backend | `http://127.0.0.1:8080` (port 8000 dipakai proses lain) |
| Panel admin | `http://127.0.0.1:8081` (static server) |
| Browser | Chrome 143 headless via Playwright 1.65.2 |
| Flutter | `flutter analyze` bersih, `flutter test` 112 lulus |

## Prasyarat

1. PHP 8.2+, Composer, SQLite atau MySQL.
2. Flutter SDK + Android/emulator atau Chrome.
3. Backend berjalan di `http://127.0.0.1:8000` (atau port lain).

```powershell
cd Backend
copy .env.example .env
composer install
php artisan key:generate
New-Item -ItemType File -Path database\database.sqlite -Force | Out-Null
php artisan migrate --seed
php artisan serve
```

```powershell
cd ..\flutter_application_1
flutter run --dart-define=AUTH_MODE=api --dart-define=API_BASE_URL=http://127.0.0.1:8000/api -d chrome
```

Panel admin terpisah: buka `Admin/index.html` lewat static server, isi API
base URL yang sama, pilih mode **Laravel API**, lalu login sebagai admin.

## Checklist alur

| # | Langkah | Endpoint / UI | Ekspektasi | Status | Bukti |
|---|---------|---------------|------------|--------|-------|
| 1 | Register nasabah | `POST /api/register` | 201, token, user role customer | **Lulus** | `e2e_api_check.mjs` butir 1 |
| 2 | Login | `POST /api/login` | token + user; salah password 401 | **Lulus** | 401 untuk password salah, 200 lewat nomor HP |
| 3 | Home ambil profil/kategori | `GET /api/me`, `/categories` | 3 kategori aktif | **Lulus** | 3 kategori, `is_demo=false` |
| 4 | Pilih kategori | UI kategori | persyaratan tampil | **Lulus (widget test)** | `flutter test` (final QA + navigation) |
| 5 | Isi form | UI elektronik/emas/BPKB | validasi 422 sesuai field | **Lulus (widget test + API)** | `POST /pawn-applications` 422 di feature test; validasi form di widget test |
| 6 | Upload foto/dokumen | `POST /pawn-applications/documents` | 201, id, tanpa path publik; MIME & 5 MB | **Lulus** | 201, label tersimpan, path tidak ada di respons; MIME salah ditolak test |
| 7 | Review & submit | `POST /pawn-applications` | 201, nomor dari server | **Lulus** | `GDK-2026-0001`, status `submitted` |
| 8 | Pengajuan di akun nasabah | `GET /pawn-applications` | hanya milik login | **Lulus** | Pengajuan muncul; akun lain 404 |
| 9 | Admin login & lihat | `/api/login`, `/admin/applications` | 403 untuk customer | **Lulus** | API 403 + browser menolak customer; panel admin menampilkan nama nasabah |
| 10 | Admin revisi/proses | `/admin/.../request-revision`, `/review` | status & timeline berubah | **Lulus** | `revision_required` lalu `under_review`, timeline bertambah; `/decision` tolak juga diuji |
| 11 | Admin penaksiran & keputusan | `/admin/.../assessment`, `/decision` | plafon, biaya, tenor tersimpan | **Lulus** | `approved`, nominal 4.000.000; approve tanpa penaksiran 422 |
| 12 | Nasabah lihat timeline/penawaran | `GET /pawn-applications/{id}` | `status_history` dari server | **Lulus** | 4+ entri timeline, nominal penawaran terlihat |
| 13 | Terima/tolak penawaran | `/accept-offer`, `/decline-offer` | keputusan tercatat | **Lulus** | Terima → transaksi aktif; tolak → `offer_declined` tanpa transaksi |
| 14 | Transaksi terbentuk | `GET /transactions` | TRX-... muncul | **Lulus** | Nomor `TRX-`, relasi item/kategori terbaca |
| 15 | Pembayaran demo | `/demo-payment` | catatan `is_demo=true`, backend set lunas | **Lulus** | `paid_amount` 1.000.000, `payments[0].is_demo=true` |
| 16 | Riwayat konsisten | aplikasi + transaksi + notifikasi | nominal/status sama | **Lulus** | Nominal, status, dan notifikasi konsisten di respons |

## Hal yang perlu diverifikasi saat dijalankan

- [x] Token Bearer dikirim di semua endpoint privat; logout menghapus token
      (setelah logout `GET /me` → 401).
- [x] Respons 422 dari Laravel dipetakan ke field Flutter (`fieldErrors`) —
      respons 422 backend diuji; pemetaan `ApiErrorMapper` diuji unit test.
- [x] Error jaringan/timeout menampilkan pesan ramah, bukan data palsu —
      diuji di test komponen/state Flutter.
- [x] Multipart upload benar-benar masuk `storage/app/private` —
      berkas ada di `Backend/storage/app/private/documents/...` dan dapat
      diunduh admin sebagai attachment.
- [x] Pagination `meta.total/current_page` sesuai tampilan "Muat Lebih
      Banyak" — respons admin memuat `data`, `links`, `meta`.
- [x] Nominal dan status konsisten antara pengajuan, penawaran, transaksi,
      pembayaran, riwayat, dan notifikasi.
- [x] User lain tidak bisa membaca pengajuan/transaksi/dokumen akun ini
      (404/403), termasuk lewat endpoint admin oleh customer (403).

## Perintah yang dijalankan

```powershell
# Backend
php artisan migrate:fresh --seed --force
php artisan test
php -S 127.0.0.1:8080 -t public

# Integrasi API (tanpa emulator/browser)
node Backend\e2e_api_check.mjs http://127.0.0.1:8080/api

# Panel admin di browser sungguhan
php -S 127.0.0.1:8081 -t Admin
node Admin\browser_check.cjs

# Flutter
flutter analyze
flutter test
```

## Output pengujian

### `php artisan test`

```text
  PASS  Tests\Feature\AuthTest
  ✓ register validates input and returns token
  ✓ login rejects wrong password with 401
  ✓ admin endpoint rejects customer
  ✓ admin endpoint allows admin

  PASS  Tests\Feature\DocumentSecurityTest
  ✓ invalid file type is rejected
  ✓ private document is not public

  PASS  Tests\Feature\EndToEndFlowTest
  ✓ full customer and admin flow

  PASS  Tests\Unit\ExampleTest
  ✓ that true is true

  Tests:    8 passed (77 assertions)
  Duration: 3.98s
```

### `node Backend/e2e_api_check.mjs`

```text
...
LULUS: POST /admin/applications/3/review -> 200
LULUS: Admin dapat memulai review (under_review)
LULUS: POST /admin/applications/3/decision -> 200
LULUS: Keputusan admin menolak pengajuan tercatat
LULUS: POST /admin/applications/4/decision -> 422
LULUS: Approve tanpa penaksiran ditolak 422
LULUS: POST /pawn-applications/4/decline-offer -> 200
LULUS: Nasabah dapat menolak penawaran
LULUS: Penawaran ditolak tidak membuat transaksi
LULUS: GET /admin/applications/2/documents/2 -> 403
LULUS: Customer tidak dapat mengunduh dokumen privat admin (403)
LULUS: Admin dapat mengunduh dokumen privat
LULUS: Dokumen privat dikirim sebagai attachment
LULUS: GET /documents/2 -> 404
LULUS: Tidak ada endpoint dokumen publik (404)
LULUS: POST /logout -> 200
LULUS: GET /me -> 401
LULUS: Logout menghapus token akses

RINGKASAN: 90 pemeriksaan lulus.
```

Log lengkap: `e2e_api_result.log` di root project.

### `node Admin/browser_check.cjs`

```text
LULUS: Akun customer browser dibuat untuk uji role
LULUS: Panel admin terbuka di browser
LULUS: Form login admin tampil pada mode Laravel API
LULUS: Login admin berhasil dan aktor ditampilkan
LULUS: Daftar pengajuan dari API tampil
LULUS: Nama nasabah (field applicant) tampil di tabel
LULUS: Detail pengajuan menampilkan nasabah
LULUS: Dokumen privat tampil di detail
LULUS: Preview/download dokumen privat berhasil dengan Bearer token
LULUS: Login customer ditolak panel admin (middleware role/UI)
LULUS: Tidak ada error JavaScript di panel admin

RINGKASAN: panel admin teruji di browser dengan backend berjalan.
```

Log lengkap: `admin_browser_result.log` di root project.

### Flutter

```text
Analyzing flutter_application_1...
No issues found! (ran in 1.6s)

00:11 +112: All tests passed!
```

## Catatan keterbatasan

- Uji UI Flutter dijalankan sebagai widget test; emulator/perangkat Android
  belum tersedia di mesin ini.
- Panduan SQL MySQL/Laragon ada di `Database/gadaikan_laragon.sql`; skrip
  sudah dicocokkan dengan 18 migrasi, tetapi belum diimpor ke MySQL karena
  Laragon/MySQL tidak terpasang di mesin ini.
