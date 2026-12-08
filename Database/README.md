# Database MySQL/MariaDB untuk Laragon

Folder ini berisi skrip siap impor untuk menjalankan backend Gadaikan di
Laragon:

- `gadaikan_laragon.sql` — membuat database `gadaikan`, 18 tabel, penanda
  migrasi, dan data demo.

## Cara impor

### Opsi A: phpMyAdmin

1. Buka Laragon → **Database** (phpMyAdmin/HeidiSQL).
2. Pilih tab **Import**, pilih `Database/gadaikan_laragon.sql`, lalu **Go**.
3. Database `gadaikan` dibuat otomatis.

### Opsi B: terminal (MySQL client Laragon)

```powershell
# dari root project
C:\laragon\bin\mysql\mysql-*\bin\mysql.exe -u root < Database\gadaikan_laragon.sql
```

Atau jika `mysql` sudah ada di PATH:

```powershell
mysql -u root < Database\gadaikan_laragon.sql
```

## Konfigurasi backend

Ubah `Backend/.env`:

```dotenv
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=gadaikan
DB_USERNAME=root
DB_PASSWORD=
```

Lalu cek koneksi:

```powershell
cd Backend
php artisan migrate:status
php artisan serve
```

Skrip sudah mengisi tabel `migrations`, jadi `php artisan migrate` tidak
mencoba membuat ulang tabel. Untuk memulai dari nol, gunakan
`php artisan migrate:fresh --seed` (akan menghapus data yang ada).

## Isi database

| Tabel | Keterangan |
|-------|------------|
| `users`, `user_profiles`, `personal_access_tokens` | akun, profil, token Sanctum |
| `categories` | 3 kategori: elektronik, emas, bpkb |
| `pawn_applications`, `pawn_items`, `pawn_documents` | pengajuan, detail barang, dokumen privat |
| `pawn_assessments`, `pawn_offers` | penaksiran dan penawaran |
| `pawn_transactions`, `payments` | transaksi dan pembayaran demo |
| `notifications`, `application_status_histories`, `admin_activity_logs` | notifikasi, timeline, audit admin |
| `outlets`, `promotions`, `faqs`, `simulation_configs` | konten dan konfigurasi simulasi |

Data demo menyertakan satu admin dan satu customer, tiga kategori, konfigurasi
simulasi, satu outlet, satu promo, dan satu FAQ. Password di-hash dengan bcrypt.

## Akun demo

| Peran | Identitas | Kata sandi |
|-------|-----------|------------|
| Admin | `admin.demo@gadaikan.test` | `demo1234` |
| Customer | `pelanggan.demo@gadaikan.test` | `demo1234` |

Ganti kredensial dan data demo sebelum penggunaan produksi.

## Catatan verifikasi

Skrip disusun dari 18 migrasi di `Backend/database/migrations` dan diperiksa
secara sintaks dengan parser MySQL (`node-sql-parser`). Skrip **belum diimpor
ke MySQL sungguhan** karena Laragon/MySQL tidak terpasang di mesin tempat QA
dijalankan. Jalankan impor di atas, lalu `php artisan migrate:status` untuk
memastikan semuanya cocok.
