# 🛍️ Kulak

**Kulak** adalah aplikasi marketplace barang bekas yang menghubungkan penjual dan pembeli dalam satu platform. Kulak dikembangkan menggunakan Flutter sebagai aplikasi mobile dan Laravel sebagai backend REST API.

## 📱 Download Aplikasi

[**Download Kulak untuk Android (APK)**](https://github.com/Gyfandi/Kulak/releases/latest)

> APK tersedia melalui halaman GitHub Releases.

## ✨ Fitur Utama

- **Autentikasi:** Registrasi dan login pengguna.
- **Katalog Barang:** Menampilkan dan menjelajahi barang bekas.
- **Detail Barang:** Melihat informasi dan detail produk.
- **Favorit:** Menyimpan barang yang diminati.
- **Pelaporan:** Melaporkan barang yang bermasalah.
- **Profil Pengguna:** Melihat dan mengelola informasi profil.
- **Integrasi API:** Komunikasi aplikasi Flutter dengan backend Laravel.

## 🛠️ Teknologi

| Komponen | Teknologi |
|---|---|
| Mobile Frontend | Flutter & Dart |
| Backend | Laravel 12 |
| API | REST API |
| Database | MySQL |
| HTTP Client | Dio |
| Autentikasi | JWT |
| Hosting Backend | Rimbra |

## 📂 Struktur Project

```text
Kulak/
├── frontend/                 # Aplikasi Flutter
│   ├── android/
│   ├── assets/
│   ├── lib/
│   ├── test/
│   └── pubspec.yaml
│
├── backend/                  # Laravel REST API
│   ├── app/
│   ├── bootstrap/
│   ├── config/
│   ├── database/
│   ├── routes/
│   ├── storage/
│   └── composer.json
│
└── README.md
```

## ⚙️ Persyaratan

Untuk menjalankan project secara lokal, siapkan:

- Flutter SDK
- Dart SDK
- Android Studio atau Visual Studio Code
- PHP dan Composer
- MySQL
- Git

## 🚀 Instalasi dan Menjalankan Project

### 1. Clone Repository

```bash
git clone https://github.com/Gyfandi/Kulak.git
cd Kulak
```

### 2. Menjalankan Backend

Masuk ke direktori backend:

```bash
cd backend
```

Instal dependency:

```bash
composer install
```

Salin konfigurasi environment:

```powershell
Copy-Item .env.example .env
```

Atur konfigurasi database pada file `.env`, kemudian jalankan:

```bash
php artisan key:generate
php artisan migrate
php artisan serve
```

Backend lokal secara default tersedia di:

```text
http://127.0.0.1:8000
```

### 3. Menjalankan Frontend

Buka terminal baru dan masuk ke direktori frontend:

```bash
cd frontend
```

Instal dependency:

```bash
flutter pub get
```

Jalankan aplikasi:

```bash
flutter run
```

## 🔗 Konfigurasi API

Aplikasi menggunakan alamat API production:

```text
https://kulak.rimbra.live/api
```

Konfigurasi URL API berada pada:

```text
frontend/lib/data/api/api_client.dart
```

Untuk mengganti alamat API ketika menjalankan aplikasi, gunakan:

```bash
flutter run --dart-define=API_BASE_URL=https://alamat-api-anda/api
```

Pastikan alamat API dapat diakses oleh perangkat yang menjalankan aplikasi.

## 📦 Build APK Release

Masuk ke direktori frontend:

```bash
cd frontend
```

Jalankan perintah:

```bash
flutter clean
flutter pub get
flutter build apk --release
```

Hasil APK tersedia di:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 🌐 Production

Backend Kulak telah di-deploy dan dapat diakses melalui:

- **API Base URL:** https://kulak.rimbra.live/api
- **Hosting:** Rimbra
- **Database:** MySQL

## 🔒 Keamanan

- File `.env` tidak disimpan di repository.
- Kredensial database dan secret key tidak boleh dipublikasikan.
- Token autentikasi digunakan untuk mengakses endpoint yang memerlukan autentikasi.
- Jangan mengunggah file konfigurasi yang berisi informasi rahasia.

## 👨‍💻 Repository

**GitHub:** [Gyfandi/Kulak](https://github.com/Gyfandi/Kulak)

---

<p align="center">
  <b>Kulak</b><br>
  Marketplace Barang Bekas
</p>
