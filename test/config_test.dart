
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/supabase_config.dart';

void main() {
  group('SupabaseConfig.validate', () {
    test('menerima URL HTTPS dan key yang valid', () {
      expect(
        SupabaseConfig.validate(
          url: 'https://example.supabase.co',
          anonKey: 'test-publishable-key',
        ),
        isTrue,
      );
    });

    test('menolak URL kosong', () {
      expect(
        SupabaseConfig.validate(url: '', anonKey: 'test-key'),
        isFalse,
      );
    });

    test('menolak key kosong', () {
      expect(
        SupabaseConfig.validate(
          url: 'https://example.supabase.co',
          anonKey: '',
        ),
        isFalse,
      );
    });

    test('menolak skema selain HTTP/HTTPS', () {
      expect(
        SupabaseConfig.validate(
          url: 'ftp://example.supabase.co',
          anonKey: 'test-key',
        ),
        isFalse,
      );
    });
  });

  group('SupabaseConfig.getErrorMessage', () {
    test('menampilkan pesan saat URL atau key kosong', () {
      expect(
        SupabaseConfig.getErrorMessage(url: '', anonKey: ''),
        contains('belum tersedia'),
      );
    });

    test('menampilkan pesan saat konfigurasi tidak valid', () {
      expect(
        SupabaseConfig.getErrorMessage(
          url: 'invalid-url',
          anonKey: 'test-key',
        ),
        contains('tidak valid'),
      );
    });
  });
}
