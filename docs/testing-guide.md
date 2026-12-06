# Panduan Pengujian API dan Keamanan Token

Cakupan: login, refresh, logout, daftar barang, error 401, parsing DTO, dan validasi keamanan
token (tersimpan di secure storage, tidak tampil di log, akses tanpa token ditolak).

## 1. Isi paket

| File | Taruh di repo | Fungsi |
|---|---|---|
| `docs/postman/Kulak-API.postman_collection.json` | `docs/postman/` (root repo) | 27 request, 74 assertion untuk uji API ke backend |
| `api_client_testability.patch` | terapkan dari root repo | 1 perubahan kecil di `api_client.dart` agar bisa diuji |
| `frontend/test/support/fakes.dart` | `frontend/test/support/` | server palsu dan secure storage palsu |
| `frontend/test/token_storage_test.dart` | `frontend/test/` | token tersimpan di secure storage |
| `frontend/test/api_client_test.dart` | `frontend/test/` | header Bearer, 401, refresh, tanpa token |
| `frontend/test/auth_api_test.dart` | `frontend/test/` | login, register, logout, getMe |
| `frontend/test/dto_parsing_test.dart` | `frontend/test/` | parsing DTO dan ApiException |
| `frontend/test/security_test.dart` | `frontend/test/` | token tidak di log dan tidak di penyimpanan biasa |

## 2. Menyiapkan backend (untuk Postman)

Dari folder `backend`:

```bash
composer install
cp .env.example .env        # Windows: Copy-Item .env.example .env
php artisan key:generate
php artisan jwt:secret      # WAJIB. Tidak ada di README dan JWT_SECRET tidak ada di .env.example
php artisan migrate
php artisan serve           # http://127.0.0.1:8000
```

Tanpa `php artisan jwt:secret`, login akan gagal dengan error 500. Seeder hanya membuat satu
pengguna dan tidak membuat barang, jadi koleksi Postman membuat barang ujinya sendiri.

## 3. Menjalankan Postman

1. Import `Kulak-API.postman_collection.json`.
2. Pastikan variabel koleksi `base_url` = `http://localhost:8000/api` (ubah jika berbeda).
3. Klik kanan koleksi, **Run collection**, jalankan semua. **Urutan penting**: folder bawah memakai
   token dari folder atas. Jangan menjalankan request satu per satu dari tengah.
4. Hasil yang diharapkan: 27 request, 0 gagal.

Alternatif lewat terminal (untuk tangkapan layar bukti):
```bash
npx newman run docs/postman/Kulak-API.postman_collection.json --env-var "base_url=http://localhost:8000/api"
```

Request "token lama ditolak setelah refresh" bergantung pada konfigurasi bawaan JWT
(`JWT_BLACKLIST_ENABLED=true`, `JWT_BLACKLIST_GRACE_PERIOD=0`). Kalau ada yang mengubah nilainya,
request itu akan gagal, dan itu bukan bug di koleksi.

## 4. Menjalankan unit test Flutter

Dari root repo, terapkan patch (menambah parameter `httpClientAdapter` pada `ApiClient`):
```bash
git apply api_client_testability.patch
```
Lalu dari folder `frontend`:
```bash
flutter pub get
flutter analyze
flutter test
flutter test --reporter expanded     # daftar nama tiap tes, untuk tangkapan layar
```

Perubahan di `ApiClient` tidak memengaruhi aplikasi: parameter baru bersifat opsional dan
hanya dipakai di tes.

## 5. Kebutuhan dan buktinya

| Kebutuhan | Postman | Unit test |
|---|---|---|
| Login | folder 1: sukses, password salah (401), body kosong (422) | `auth_api_test` (login) |
| Register | folder 1: sukses, email ganda, password pendek, konfirmasi beda | `auth_api_test` (register) |
| Refresh token | folder 5: token baru, token lama ditolak | `api_client_test`: 401, refresh, ulang request |
| Logout | folder 6: sukses, token tidak berlaku lagi | `auth_api_test` (logout) |
| Daftar barang | folder 3: buat barang, daftar, detail, 404 | `dto_parsing_test` (Product) |
| Error 401 | folder 4: tanpa token, token asal-asalan | `api_client_test`, `auth_api_test` (getMe) |
| Parsing DTO | pengecekan field dan tipe di tiap response | `dto_parsing_test` |
| Token di secure storage | - | `token_storage_test`, `auth_api_test`, `security_test` |
| Token tidak tampil di log | - | `security_test` (LogInterceptor, print/debugPrint, FCM) |
| Akses tanpa token ditolak | folder 4 (`/me`, `/favorites`, `POST /items`, logout) | `api_client_test`, `auth_api_test` |

Catatan: `GET /items` dan `GET /items/{id}` memang **publik** menurut `routes/api.php`, jadi
"akses tanpa token ditolak" diuji pada endpoint yang terlindungi (`/me`, `/favorites`, `POST /items`).

## 6. Temuan yang perlu diperbaiki

1. **`notif_service.dart` baris 27** mencetak token FCM ke log: `debugPrint('FCM TOKEN: ...')`.
   Hapus baris itu (file milik E). Sampai diperbaiki, satu tes di `security_test.dart`
   ("token FCM juga tidak dicetak ke log") akan gagal, dan memang itu tujuannya.
2. **`register_screen.dart` baris 128** menolak password kurang dari 6 karakter, padahal backend
   mensyaratkan minimal 8. Pengguna dengan password 6 atau 7 karakter lolos form lalu mendapat
   error 422 dari server. Ubah menjadi `if (v.length < 8) return 'Minimal 8 karakter';`.
3. **`.env.example` dan README backend** belum menyebut `JWT_SECRET` dan `php artisan jwt:secret`
   (lihat bagian 2). Beri tahu pemegang backend.
4. **Alamat backend di `api_client.dart`**: bawaannya `http://localhost:8000/api`. Itu benar untuk
   browser, tetapi di emulator Android harus `http://10.0.2.2:8000/api`, dan di HP asli memakai IP
   laptop: `flutter run --dart-define=API_BASE_URL=http://IP-LAPTOP:8000/api`.
5. **HTTP tanpa enkripsi di Android**: manifest belum mengizinkan lalu lintas HTTP biasa. Kalau
   muncul error "Cleartext HTTP traffic not permitted", tambahkan
   `android:usesCleartextTraffic="true"` pada `<application>` di
   `frontend/android/app/src/main/AndroidManifest.xml` hanya untuk pengembangan. Untuk produksi
   pakai HTTPS.

## 7. Bukti yang dikumpulkan (PDF/JPG, maks 2 MB)

- Hasil Postman Collection Runner (semua hijau)
- Satu tangkapan layar respons 401 tanpa token
- Hasil `flutter test --reporter expanded`
- Hasil `flutter analyze` tanpa error
- Riwayat commit

## 8. Batasan paket ini

- Koleksi Postman diuji dengan server tiruan yang meniru `routes/api.php` dan `AuthController`
  (27 request, 0 gagal; dengan blacklist yang sengaja dirusak, 4 assertion gagal sebagaimana mestinya).
  **Belum dijalankan terhadap backend Laravel asli.** Jalankan sendiri dan laporkan jika ada
  perbedaan status atau pesan.
- Unit test Dart **belum dijalankan** (Dart tidak tersedia di tempat penulisan). Jalankan
  `flutter test` dan kirim hasilnya jika ada yang merah.
