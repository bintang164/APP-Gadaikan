# APP-Gadaikan

Aplikasi pengajuan gadai digital (Flutter + Laravel) dengan panel admin web.

## Struktur Project

| Folder | Isi |
| --- | --- |
| `frontend/` | Aplikasi mobile Flutter (Android, iOS, Web, Windows, Linux, macOS) |
| `Backend/` | REST API Laravel (auth, pengajuan gadai, dokumen, transaksi, admin) |
| `Admin/` | Dashboard admin web statis (HTML/CSS/JS) |
| `Database/` | Dump SQL database Laragon |

## Menjalankan

### Backend (Laravel + MySQL Laragon)

1. Nyalakan MySQL di Laragon, buat database `gadaikan` (atau import
   `Database/gadaikan_laragon.sql`).
2. Siapkan backend:

```bash
cd Backend
cp .env.example .env   # sesuaikan DB_* dengan MySQL Laragon (default: root, tanpa password)
composer install
php artisan key:generate
php artisan migrate --seed
php artisan serve --host=0.0.0.0 --port=8000
```

### Frontend (Flutter, terhubung ke Laravel)

Jalankan dengan `AUTH_MODE=api` dan `API_BASE_URL` sesuai target:

```bash
cd frontend
flutter pub get

# Android emulator (10.0.2.2 = localhost di mesin host)
flutter run --dart-define=AUTH_MODE=api --dart-define=API_BASE_URL=http://10.0.2.2:8000/api

# Windows desktop / Chrome
flutter run -d windows --dart-define=AUTH_MODE=api --dart-define=API_BASE_URL=http://127.0.0.1:8000/api

# HP fisik (satu Wi-Fi dengan laptop; ganti IP sesuai IP laptop, izinkan firewall bila diminta)
flutter run --dart-define=AUTH_MODE=api --dart-define=API_BASE_URL=http://IP-LAPTOP:8000/api
```

Di VS Code tersedia konfigurasi siap pakai di `frontend/.vscode/launch.json`
(Gadaikan API Android Emulator / Windows-Chrome / HP Fisik Wi-Fi / Mock).

Akun demo hasil seeder:

| Peran | Email / HP | Password |
| --- | --- | --- |
| Admin | `admin.demo@gadaikan.test` | `demo1234` |
| Pelanggan | daftar lewat form registrasi di aplikasi | — |

### Admin Web

Buka `Admin/index.html` melalui web server lokal (mis. Laragon / `npx serve Admin`).

## Catatan

Histori commit disusun per fitur (database, backend API, panel admin, dan
layar-layar Flutter) agar mudah ditelusuri. Folder hasil build Flutter
(`frontend/build/`, `frontend/.dart_tool/`) dan dependensi backend
(`Backend/vendor/`) tidak ikut ter-commit.

## Kontributor

- [@bintang164](https://github.com/bintang164) — pengembang utama (backend Laravel, aplikasi Flutter, dan panel admin web)
