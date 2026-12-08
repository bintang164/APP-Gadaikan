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

### Backend (Laravel)

```bash
cd Backend
cp .env.example .env
composer install
php artisan key:generate
php artisan migrate --seed
php artisan serve
```

### Frontend (Flutter)

```bash
cd frontend
flutter pub get
flutter run
```

### Admin Web

Buka `Admin/index.html` melalui web server lokal (mis. Laragon / `npx serve Admin`).

## Catatan

Histori commit disusun per fitur (database, backend API, panel admin, dan
layar-layar Flutter) agar mudah ditelusuri. Folder hasil build Flutter
(`frontend/build/`, `frontend/.dart_tool/`) dan dependensi backend
(`Backend/vendor/`) tidak ikut ter-commit.

## Kontributor

- [@bintang164](https://github.com/bintang164) — pengembang utama (backend Laravel, aplikasi Flutter, dan panel admin web)
