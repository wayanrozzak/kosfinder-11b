
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  // Memeriksa validitas konfigurasi Supabase.
  static bool validate({
    required String url,
    required String anonKey,
  }) {
    final uri = Uri.tryParse(url);

    return url.isNotEmpty &&
        anonKey.isNotEmpty &&
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  static bool get isValid {
    return validate(
      url: url,
      anonKey: anonKey,
    );
  }

  // Menghasilkan pesan kesalahan konfigurasi.
  static String getErrorMessage({
    required String url,
    required String anonKey,
  }) {
    if (url.isEmpty || anonKey.isEmpty) {
      return 'Konfigurasi Supabase belum tersedia. '
          'Jalankan aplikasi dengan SUPABASE_URL '
          'dan SUPABASE_ANON_KEY.';
    }

    return 'Konfigurasi Supabase tidak valid. '
        'Periksa kembali pengaturan aplikasi.';
  }

  static String get errorMessage {
    return getErrorMessage(
      url: url,
      anonKey: anonKey,
    );
  }
}
