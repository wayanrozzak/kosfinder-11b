import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    this.shouldFailLogin = false,
    this.shouldFailNetwork = false,
  });

  final bool shouldFailLogin;
  final bool shouldFailNetwork;

  String? _activeUserId;
  String? _activeEmail;

  @override
  String? get currentUserId => _activeUserId;

  @override
  String? get currentUserEmail => _activeEmail;

  @override
  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Email dan kata sandi wajib diisi.',
      );
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Format email tidak valid.',
      );
    }
    if (shouldFailNetwork) {
      throw const AuthRepositoryException(
        type: AuthErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }

    _activeUserId = 'user-123';
    _activeEmail = trimmed;
    return _activeUserId;
  }

  @override
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Email dan kata sandi wajib diisi.',
      );
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Format email tidak valid.',
      );
    }
    if (shouldFailNetwork) {
      throw const AuthRepositoryException(
        type: AuthErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }
    if (shouldFailLogin) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidCredentials,
        message: 'Email atau kata sandi tidak sesuai.',
      );
    }

    _activeUserId = 'user-123';
    _activeEmail = trimmed;
    return _activeUserId;
  }

  @override
  Future<void> logout() async {
    _activeUserId = null;
    _activeEmail = null;
  }
}

void main() {
  group('T07 AuthRepository & AuthProvider (US03)', () {
    test('US03-AC1: register dan login valid mengubah status terautentikasi',
        () async {
      final provider = AuthProvider(repository: _FakeAuthRepository());

      final registered = await provider.register(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(registered, isTrue);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.userEmail, equals('pemilik@example.com'));

      await provider.logout();
      expect(provider.isAuthenticated, isFalse);

      final loggedIn = await provider.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(loggedIn, isTrue);
      expect(provider.isAuthenticated, isTrue);
    });

    test('US03-AC2: input kosong dan format email tidak valid ditolak',
        () async {
      final provider = AuthProvider(repository: _FakeAuthRepository());

      final emptyResult = await provider.login(email: '', password: '');
      expect(emptyResult, isFalse);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, equals('Email dan kata sandi wajib diisi.'));

      final badEmailResult = await provider.login(
        email: 'bukan-email',
        password: 'password123',
      );
      expect(badEmailResult, isFalse);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, equals('Format email tidak valid.'));
    });

    test('US03-AC2: kredensial keliru menampilkan pesan aman', () async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(shouldFailLogin: true),
      );

      final result = await provider.login(
        email: 'salah@example.com',
        password: 'wrongpassword',
      );
      expect(result, isFalse);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.errorMessage, equals('Email atau kata sandi tidak sesuai.'));
    });

    test('US03-AC2: gagal jaringan menampilkan pesan koneksi gagal', () async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(shouldFailNetwork: true),
      );

      final result = await provider.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(result, isFalse);
      expect(
        provider.errorMessage,
        equals('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
      );
    });

    test('US03-AC3: logout mereset state autentikasi', () async {
      final provider = AuthProvider(repository: _FakeAuthRepository());
      await provider.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(provider.isAuthenticated, isTrue);

      final loggedOut = await provider.logout();
      expect(loggedOut, isTrue);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.userId, isNull);
      expect(provider.userEmail, isNull);
    });
  });
}