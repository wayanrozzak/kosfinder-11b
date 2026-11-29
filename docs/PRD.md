# Product Requirements Document (PRD) — KosFinder (Versi 1)

## 1. Masalah dan Tujuan Produk
**Masalah:** Informasi kos tersebar di media sosial, grup WhatsApp, dan mulut ke mulut sehingga calon penyewa sulit membandingkan harga, fasilitas, area, dan ketersediaan kamar dalam satu tempat. Di sisi lain, pemilik kos kesulitan memperbarui harga dan jumlah kamar kosong secara terpusat.

**Tujuan Terukur (Versi 1):**
- 100% alur pencarian publik (daftar, cari, filter, detail kos) dapat diakses calon penyewa tanpa login dalam satu aplikasi Android.
- 100% data kos memiliki atribut lengkap (nama, area, alamat, harga, kamar, fasilitas, tipe, kontak, deskripsi) dan perubahan status kamar `0` langsung tampil sebagai `"Penuh"`.
- 100% operasi tambah, ubah, dan hapus data kos dilindungi otorisasi backend (Supabase RLS) sehingga pemilik tidak dapat memodifikasi kos milik pemilik lain.

## 2. Pengguna dan Hak Akses
| Peran | Autentikasi | Hak Akses |
|---|---|---|
| **Calon Penyewa** | Tidak perlu login | Melihat daftar kos, mencari (nama/area), memfilter (harga & fasilitas), dan melihat detail kos. |
| **Pemilik Kos** | Wajib login (email & password) | Seluruh akses publik + menu khusus untuk melihat, menambah, mengubah, dan menghapus **kos miliknya sendiri** (dapat mengelola lebih dari satu kos). |

## 3. Ruang Lingkup Versi 1
**In-Scope:**
- Daftar kos publik (kartu menampilkan **nama kos**, **area**, **harga/bulan**).
- Detail kos lengkap (nama, area, alamat lengkap, harga/bulan, jumlah kamar tersedia atau status `"Penuh"` bila `0`, fasilitas dari 4 pilihan tetap, tipe `Putra`/`Putri`/`Campur` hanya di detail, nomor kontak pemilik sebagai teks, deskripsi singkat).
- Pencarian berdasarkan nama kos & area (*case-insensitive*), filter rentang harga (hanya min `>= min`, hanya maks `<= maks`, keduanya kosong tanpa batas, tolak bila `min > maks`), dan filter 4 fasilitas tetap (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Parkir`).
- Register, login, dan logout pemilik kos dengan email dan password (konfirmasi email Supabase tetap aktif sebagai pengaturan yang disarankan; boleh dinonaktifkan sementara lewat pengaturan Supabase untuk demo/pengujian dan wajib ditinjau ulang sebelum penggunaan nyata).
- Menu khusus pemilik: lihat daftar kos milik sendiri, tambah kos, ubah kos, dan hapus kos dengan dialog konfirmasi.

**Out-of-Scope (Tidak Dibuat di Versi 1):**
- Filter berdasarkan tipe kos (`Putra`/`Putri`/`Campur`) dan input fasilitas bebas di luar 4 pilihan tetap.
- Pembayaran online atau transaksi sewa di dalam aplikasi.
- Chat / pesan langsung dan integrasi eksternal tombol WhatsApp atau telepon.
- Ulasan/rating penyewa, rekomendasi AI, verifikasi identitas pemilik, upload foto kos, dan peta interaktif.

## 4. Non-Functional Requirements (NFR)
- **Keamanan:** Hak akses tambah, ubah, dan hapus wajib ditegakkan di backend melalui **Supabase Row Level Security (RLS)** (bukan sekadar menyembunyikan tombol UI); permintaan ubah/hapus milik pemilik lain wajib ditolak server; konfirmasi email Supabase disarankan tetap aktif (bila dinonaktifkan sementara untuk demo/pengujian, wajib ditinjau ulang sebelum penggunaan nyata); serta tidak ada API key rahasia/`service_role` atau password di kode/repo.
- **Keandalan:** Saat database kosong, pencarian nihil, input tidak valid, atau koneksi internet gagal, aplikasi tidak boleh *crash* dan wajib menampilkan pesan yang jelas beserta tombol `"Coba Lagi"` untuk kegagalan jaringan.
- **Kemudahan Penggunaan:** Informasi utama (nama, area, harga) terbaca langsung pada kartu daftar; pesan validasi form menyebut kesalahan input secara spesifik; penghapusan data wajib melalui dialog konfirmasi.
- **Performa:** Daftar awal, hasil pencarian/filter, dan halaman detail merespons dan merender status loading/hasil dari Supabase tanpa memblokir antarmuka pengguna (uji pada jaringan normal).
- **Privasi:** Data akun pemilik hanya digunakan untuk autentikasi dan kepemilikan data; pesan penolakan atau error tidak boleh membocorkan detail internal server, token, atau data sensitif pengguna lain.

## 5. User Stories
- **US01:** Sebagai calon penyewa, saya ingin melihat daftar kos dan membuka detail informasinya tanpa login, agar dapat membandingkan pilihan kos dengan mudah.
- **US02:** Sebagai calon penyewa, saya ingin mencari kos berdasarkan nama atau area serta menyaring berdasarkan rentang harga dan fasilitas, agar cepat menemukan kos yang sesuai kebutuhan.
- **US03:** Sebagai pemilik kos, saya ingin mendaftar, login, dan logout menggunakan email dan password, agar dapat mengakses menu pengelolaan kos milik saya.
- **US04:** Sebagai pemilik kos yang sudah login, saya ingin melihat, menambah, mengubah, dan menghapus data kos milik saya sendiri, agar informasi kos selalu mutakhir dan aman dari pihak lain.

## 6. Acceptance Criteria (AC)
- **US01-AC1 (Daftar & Detail Kos):** *Given* data kos tersedia di Supabase, *When* pengguna membuka daftar kos lalu memilih satu kartu kos, *Then* kartu menampilkan nama kos, area, dan harga, sedangkan halaman detail menampilkan seluruh 9 atribut wajib termasuk status `"Penuh"` bila jumlah kamar `0` dan nomor kontak sebagai teks.
- **US01-AC2 (Database Kos Kosong):** *Given* belum ada data kos di database, *When* pengguna membuka daftar kos, *Then* aplikasi menampilkan pesan `"Belum ada data kos tersedia"` tanpa *crash*.
- **US01-AC3 (Koneksi Gagal pada Daftar/Detail):** *Given* koneksi internet mati atau server gagal merespons, *When* pengguna memuat daftar atau detail kos, *Then* aplikasi tidak *crash*, menampilkan pesan `"Koneksi gagal. Periksa internet Anda dan coba lagi."`, dan menyediakan tombol `"Coba Lagi"`.
- **US02-AC1 (Pencarian Case-Insensitive):** *Given* data kos tersedia, *When* pengguna mencari kata kunci pada kolom pencarian (misalnya huruf kecil/kapital berbeda), *Then* daftar menampilkan kos yang nama atau areanya mengandung kata kunci tersebut tanpa membedakan huruf besar/kecil.
- **US02-AC2 (Filter Harga Valid & Fasilitas Tetap):** *Given* data kos beragam harga dan fasilitas tersedia, *When* pengguna menjalankan filter dengan hanya mengisi harga minimum (`harga >= minimum`), hanya mengisi harga maksimum (`harga <= maksimum`), mengisi keduanya valid (`minimum <= harga <= maksimum`), mengosongkan keduanya (tanpa pembatasan harga), dan/atau memilih fasilitas dari 4 opsi tetap (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Parkir`), *Then* hanya kos yang memenuhi semua kriteria aktif tersebut yang ditampilkan.
- **US02-AC3 (Pencarian/Filter Nihil):** *Given* tidak ada kos yang cocok dengan kata kunci atau filter, *When* pencarian atau filter dijalankan, *Then* aplikasi menampilkan pesan `"Kos tidak ditemukan"`.
- **US02-AC4 (Validasi Filter Harga Min > Maks):** *Given* pengguna berada pada panel/form filter harga, *When* pengguna memasukkan harga minimum lebih besar daripada harga maksimum, *Then* aplikasi menampilkan pesan validasi yang jelas dan tidak menjalankan filter.
- **US03-AC1 (Register, Login & Akses Publik):** *Given* pemilik mendaftar dan login dengan email dan password valid (sesuai status verifikasi email pada pengaturan Supabase), *When* autentikasi berhasil, *Then* pemilik masuk ke sesi aktif, tetap bisa melihat daftar/detail kos publik, dan dapat membuka menu khusus kos miliknya.
- **US03-AC2 (Login/Register Gagal & Koneksi Error):** *Given* email/password kosong, format salah, kredensial keliru, atau koneksi gagal, *When* pemilik mengirim form register/login, *Then* autentikasi ditolak dengan pesan error yang jelas tanpa *crash*.
- **US03-AC3 (Logout):** *Given* pemilik sedang login, *When* pemilik menekan logout, *Then* sesi berakhir, menu pengelolaan kos tidak lagi dapat diakses, dan aplikasi kembali ke tampilan publik.
- **US04-AC1 (Tambah Kos & Validasi Form):** *Given* pemilik berada pada form tambah kos, *When* seluruh 9 field wajib valid (harga `> 0`, jumlah kamar bilangan bulat `>= 0`, fasilitas dipilih dari 4 opsi tetap `WiFi`, `AC`, `Kamar Mandi Dalam`, `Parkir`), *Then* kos baru tersimpan ke Supabase; jika ada field wajib kosong, harga `<= 0`, atau kamar `< 0`/bukan bilangan bulat, *Then* pesan validasi tampil dan data tidak disimpan.
- **US04-AC2 (Ubah, Hapus dengan Konfirmasi & Gagal Koneksi):** *Given* pemilik mengelola kos miliknya, *When* pemilik mengubah data valid (termasuk kamar menjadi `0` → tampil `"Penuh"`) atau mengonfirmasi dialog hapus, *Then* perubahan/penghapusan tersimpan; jika batal hapus, data tetap ada; jika koneksi gagal saat simpan/hapus, tampil pesan kegagalan tanpa *crash*.
- **US04-AC3 (Penolakan Pemilik Lain oleh RLS):** *Given* pemilik B sudah login dan mencoba mengubah atau menghapus kos milik pemilik A (baik lewat celah UI maupun permintaan langsung ke backend), *When* operasi dikirim ke Supabase, *Then* policy RLS Supabase menolak permintaan, data kos milik A tidak berubah, dan aplikasi menampilkan pesan `"Anda tidak memiliki izin untuk melakukan tindakan ini"` tanpa membocorkan informasi sensitif.
