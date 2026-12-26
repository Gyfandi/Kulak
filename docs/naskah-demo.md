# Naskah Video Demo Kulak

**Durasi sasaran:** 6–8 menit
**Format:** demo aplikasi dengan lima anggota bergantian menjadi narator
**Penyaji:** Pandi, Farel, Khairus, Aldy, dan Adi

Naskah ini memandu alur rekaman, bukan teks yang harus dibaca kaku. Sesuaikan nama akun, data barang, alamat API, dan hasil yang terlihat di build final. Jangan menyebut fitur berhasil kalau belum benar-benar berfungsi saat direkam.

## Persiapan sebelum rekaman

1. Gunakan APK final atau build yang sama dengan yang akan dikumpulkan.
2. Pastikan backend hidup dan alamat API yang dipakai aplikasi sudah benar.
3. Siapkan akun demo, katalog dengan beberapa barang, dan satu barang yang aman dipakai untuk simulasi laporan. Jangan tampilkan kata sandi atau token.
4. Isi draf iklan contoh: nama barang, harga, foto, dan lokasi. Periksa dulu apakah unggah iklan sudah benar-benar tersimpan.
5. Atur ponsel ke mode jangan ganggu, bersihkan notifikasi pribadi, dan rekam layar potret dengan resolusi yang terbaca.
6. Setiap anggota bisa merekam narasinya terpisah. Editor menyatukan suara dengan rekaman layar sesuai urutan di bawah.

## Naskah utama

| Waktu | Pembicara | Arahan layar dan aksi | Narasi |
| --- | --- | --- | --- |
| 0:00–0:20 | **Pandi** | Tampilkan judul “Demo Aplikasi Kulak”, lalu ikon aplikasi atau halaman masuk. | “Halo, kami dari tim Kulak. Di video ini kami akan memperlihatkan alur penggunaan Kulak, aplikasi marketplace barang bekas yang kami kembangkan untuk membantu pengguna menemukan barang dan mengelola iklan dalam satu aplikasi.” |
| 0:20–0:50 | **Pandi** | Tahan sebentar di halaman masuk. Masukkan akun demo tanpa memperlihatkan kata sandi secara jelas, lalu tekan **Masuk**. | “Pengguna memulai dengan masuk menggunakan akun yang sudah terdaftar. Data akun diverifikasi oleh backend. Setelah berhasil masuk, aplikasi membawa pengguna ke halaman Beranda.” |
| 0:50–1:15 | **Farel** | Tampilkan hasil masuk dan tab utama. Bila perlu, buka Profil untuk memperlihatkan nama, email, dan nomor telepon demo. | “Setelah autentikasi berhasil, pengguna dapat membuka halaman utama aplikasi. Di bagian Profil, pengguna dapat melihat informasi akunnya dan mengubah data profil melalui tombol Edit Profil. Kami juga menambahkan konfirmasi sebelum pengguna keluar dari akun.” |
| 1:15–1:55 | **Khairus** | Kembali ke Beranda. Gulir katalog perlahan. Tunjukkan gambar atau placeholder, nama barang, harga, dan lokasi. Tarik layar untuk refresh bila server siap. | “Beranda menampilkan katalog barang yang tersedia. Informasi ringkas seperti nama barang, harga, gambar, dan lokasi membantu pengguna membandingkan pilihan. Katalog dapat dimuat ulang dengan menarik daftar ke bawah. Kalau koneksi terputus, aplikasi memberi tahu pengguna dan dapat menampilkan data tersimpan bila tersedia.” |
| 1:55–2:30 | **Khairus** | Buka satu kartu barang. Geser dari gambar ke deskripsi dan informasi penjual. | “Saat sebuah barang dipilih, pengguna dapat melihat detailnya, termasuk deskripsi, harga, lokasi, serta nama penjual. Dari sini pengguna dapat mempertimbangkan barang sebelum menyimpannya ke daftar favorit atau melaporkannya.” |
| 2:30–2:55 | **Khairus** | Ketuk ikon favorit pada detail, lalu buka tab **Favorit** dari navigasi bawah. Tunjukkan barang yang baru disimpan. | “Barang yang ingin diperiksa kembali dapat ditambahkan ke Favorit. Daftar ini memudahkan pengguna menemukan barang yang sudah disimpan tanpa harus mencari ulang dari katalog.” |
| 2:55–3:20 | **Adi** | Dari detail barang buka **Laporkan barang**. Pilih alasan, isi keterangan bila diperlukan, lalu tekan **Kirim laporan**. Tunjukkan hasil sukses hanya jika server membalas berhasil. | “Untuk menjaga kualitas marketplace, pengguna dapat melaporkan iklan yang bermasalah. Pengguna memilih alasan laporan, menambahkan keterangan bila perlu, lalu mengirimkannya. Setelah berhasil, aplikasi menampilkan konfirmasi bahwa laporan sudah terkirim.” |
| 3:20–3:45 | **Adi** | Buka tab **Notifikasi**. Tunjukkan daftar atau keadaan kosong. Jika ada notifikasi, tandai dibaca atau buka item terkait. | “Halaman Notifikasi menampilkan pemberitahuan yang diterima pengguna. Pengguna bisa membuka notifikasi terkait atau menandainya sudah dibaca. Jika belum ada pemberitahuan, aplikasi menampilkan keadaan kosong dengan jelas.” |
| 3:45–4:20 | **Farel** | Buka tab **Profil**, perlihatkan **Iklan Saya**. Tampilkan loading lalu daftar milik akun demo. Jika daftar kosong, gunakan akun dengan iklan contoh. | “Pada Profil, tab Iklan Saya menampilkan iklan yang dibuat oleh akun yang sedang masuk. Daftar ini membantu pemilik akun memeriksa kembali barang yang sudah dipasang. Data yang tampil harus berasal dari akun aktif, sehingga iklan pengguna lain tidak tercampur.” |
| 4:20–5:15 | **Aldy** | Buka tombol **Jual/Pasang Iklan**. Isi nama dan harga. Ambil foto menggunakan kamera, lalu ambil lokasi. Tunjukkan ringkasan sebelum menyimpan. | “Untuk memasang barang, pengguna mengisi nama dan harga, mengambil foto barang, dan dapat mengambil lokasi penjual. Form disusun agar tetap bisa digunakan pada layar yang lebih pendek atau saat ponsel diputar ke landscape. Draf nama dan harga juga dipertahankan saat aplikasi berpindah sementara ke aplikasi lain.” |
| 5:15–5:40 | **Aldy** | Tekan **Simpan Iklan** hanya jika POST `/items` sudah tersambung. Pastikan respons sukses, lalu kembali ke Iklan Saya atau Beranda dan tunjukkan hasilnya. | “Setelah informasi diperiksa, pengguna menekan Simpan Iklan. Jika penyimpanan berhasil, iklan akan dikirim ke server dan menjadi bagian dari data milik akun ini.” |
| 5:40–6:10 | **Pandi** | Kembali ke Beranda, tampilkan keseluruhan aplikasi dan tahan beberapa detik. | “Dari sisi pengembangan, Kulak menghubungkan aplikasi Flutter dengan backend API untuk autentikasi, katalog, iklan, dan laporan. Kami juga meninjau ulang alur penggunaan berdasarkan pengujian dan memperbaiki masalah yang ditemukan.” |
| 6:10–6:30 | **Semua / Adi** | Tampilkan nama anggota atau slide penutup berisi nama aplikasi dan tim. | “Itulah demo Kulak. Terima kasih sudah menyaksikan.” |

## Bagian yang perlu disesuaikan dengan build final

- **Iklan Saya:** endpoint `GET /items/mine` harus sudah tersedia dan diuji dengan akun yang benar. Jika belum, jangan tampilkan daftar seolah sudah berfungsi; lewati bagian daftar dan sebutkan sebagai keterbatasan saat ini.
- **Simpan Iklan:** layar Pasang Iklan saat ini masih memiliki TODO pengiriman API. Rekam aksi berhasil hanya setelah Aldy menyambungkan POST `/items` dan memastikan data muncul dari server. Kalau belum, cukup demonstrasikan pengisian form, kamera, lokasi, dan validasi tanpa mengklaim iklan tersimpan.
- **Laporan:** pastikan endpoint laporan aktif dan tampilkan pesan sukses hanya setelah respons sukses diterima.
- **Favorit dan notifikasi:** isi awal dapat berbeda menurut akun. Siapkan data demo lebih dulu, atau tunjukkan keadaan kosong aplikasi.
- Jangan tampilkan layar admin, edit/hapus iklan, pilih foto dari galeri, riwayat laporan, atau dark mode sebagai fitur selesai jika status pengujiannya masih N/A.

## Rencana pengambilan gambar dan penyuntingan

1. Rekam layar ponsel per segmen supaya satu kegagalan tidak mengulang seluruh video. Mulai tiap segmen dari layar yang sudah disiapkan.
2. Rekam narasi tiap pembicara di tempat tenang. Sisakan jeda singkat sebelum dan sesudah kalimat agar mudah dipotong.
3. Gunakan judul bagian sederhana: **Masuk**, **Katalog**, **Favorit dan Laporan**, **Profil**, lalu **Pasang Iklan**. Pastikan teks antarmuka tetap terbaca.
4. Potong jeda loading yang terlalu lama, tetapi jangan mengedit hasil sehingga terlihat seolah permintaan gagal menjadi berhasil.
5. Tinjau video bersama sebelum diunggah. Periksa ejaan nama, suara, keterbacaan layar, dan apakah narasi sesuai dengan hasil aplikasi.
6. Unggah ke YouTube dengan visibilitas **Unlisted**, lalu bagikan tautan video kepada tim dan masukkan ke dokumen pengumpulan.
