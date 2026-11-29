# KosFinder

KosFinder adalah aplikasi mobile pencarian dan pengelolaan kos berbasis **Flutter** yang menggunakan **Supabase** sebagai backend (database PostgreSQL, autentikasi, dan Row Level Security).

## Persyaratan Awal

Sebelum menjalankan aplikasi, pastikan Anda telah menyiapkan:
- **Flutter SDK** (beserta emulator Android atau perangkat fisik untuk menjalankan aplikasi).
- **Akses ke project Supabase** yang telah memiliki skema tabel dan policy sesuai kebutuhan proyek.

## Konfigurasi Supabase

Aplikasi membaca `SUPABASE_URL` dan `SUPABASE_ANON_KEY` melalui argumen `--dart-define` (didefinisikan pada `lib/config/supabase_config.dart`), **bukan** disimpan di dalam source code maupun di repository Git.

- **Project URL (`SUPABASE_URL`)** dan **anon/publishable key (`SUPABASE_ANON_KEY`)** diperoleh dari menu pengaturan **API** pada dashboard project Supabase Anda.
- Jangan pernah memasukkan URL proyek asli, API key asli, `service_role` key, atau password ke dalam source code, `README.md`, atau riwayat commit Git.

## Cara Menjalankan (PowerShell)

Jalankan perintah berikut melalui PowerShell dari folder root proyek dengan mengganti nilai contoh menggunakan URL dan anon key project Supabase Anda sendiri:

```powershell
flutter pub get
flutter run -d emulator-5554 --dart-define=SUPABASE_URL=https://example.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

> **Catatan:** Nilai `https://example.supabase.co` dan `your-anon-key` di atas hanyalah contoh fiktif. Jika aplikasi dijalankan tanpa `--dart-define` yang valid, aplikasi tetap dapat dibuka dan menampilkan pesan instruksi konfigurasi pada layar awal.
