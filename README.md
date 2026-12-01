# Kulak

Kulak adalah aplikasi marketplace barang bekas yang terdiri dari Flutter sebagai frontend dan Laravel sebagai backend API.

## Struktur Project

- `frontend/`: Flutter application
- `backend/`: Laravel REST API

## Frontend (Flutter)

Jalankan dari folder `frontend`:

- `flutter pub get`
- `flutter run`

## Backend (Laravel)

Jalankan dari folder `backend`:

- `composer install`
- `php artisan key:generate`
- `php artisan migrate`
- `php artisan serve`

Backend berjalan di `http://127.0.0.1:8000`.

Jika file `.env` belum tersedia, salin `.env.example` menjadi `.env` menggunakan perintah `Copy-Item .env.example .env`. Sesuaikan konfigurasi database sebelum menjalankan migrasi.

## Catatan

- File `.env` tidak disimpan di Git.
- Folder `vendor`, `.dart_tool`, dan hasil build tidak disimpan di Git.
- Pastikan konfigurasi koneksi API frontend sesuai dengan alamat backend.
