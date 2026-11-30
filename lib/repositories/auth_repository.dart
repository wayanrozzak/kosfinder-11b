import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Kategori error autentikasi agar error jaringan dan kredensial terpisah jelas.
enum AuthErrorType {
  invalidInput,
  invalidCredentials,
  network,
  server,
  unknown,
}

/// Exception aman bagi pengguna yang dilempar oleh [AuthRepository].
class AuthRepositoryException implements Exception {
  const AuthRepositoryException({
    required this.type,
    required this.message,
  });

  final AuthErrorType type;
  final String message;

  @override
  String toString() => 'AuthRepositoryException($type): $message';
}

/// Repository untuk autentikasi email & password pemilik kos via Supabase Auth.
class AuthRepository {
  AuthRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Mengambil ID pengguna aktif saat ini, atau `null` jika belum login.
  String? get currentUserId => _supabase.auth.currentUser?.id;

  /// Mengambil email pengguna aktif saat ini, atau `null` jika belum login.
  String? get currentUserEmail => _supabase.auth.currentUser?.email;

  /// Mendaftarkan akun pemilik baru dengan [email] dan [password].
  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _validateCredentials(email, password);

    try {
      final response = await _supabase.auth.signUp(
        email: normalizedEmail,
        password: password,
      );
      return response.user?.id ?? _supabase.auth.currentUser?.id;
    } catch (error) {
      throw _mapAuthException(error, isRegister: true);
    }
  }

  /// Masuk ke akun pemilik menggunakan [email] dan [password].
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _validateCredentials(email, password);

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
      return response.user?.id ?? _supabase.auth.currentUser?.id;
    } catch (error) {
      throw _mapAuthException(error, isRegister: false);
    }
  }

  /// Keluar dari sesi autentikasi aktif saat ini.
  Future<void> logout() async {
    try {
      await _supabase.auth.signOut();
    } catch (error) {
      throw _mapAuthException(error, isRegister: false);
    }
  }

  String _validateCredentials(String email, String password) {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Email dan kata sandi wajib diisi.',
      );
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmedEmail)) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Format email tidak valid.',
      );
    }

    if (password.length < 6) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Kata sandi minimal 6 karakter.',
      );
    }

    return trimmedEmail;
  }

  AuthRepositoryException _mapAuthException(
    Object error, {
    required bool isRegister,
  }) {
    if (error is AuthRepositoryException) {
      return error;
    }

    if (_isNetworkError(error)) {
      return const AuthRepositoryException(
        type: AuthErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }

    if (error is AuthException) {
      final lowerMessage = error.message.toLowerCase();
      if (lowerMessage.contains('network') ||
          lowerMessage.contains('socket') ||
          lowerMessage.contains('failed host lookup') ||
          lowerMessage.contains('timed out')) {
        return const AuthRepositoryException(
          type: AuthErrorType.network,
          message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
        );
      }

      if (isRegister && lowerMessage.contains('already registered')) {
        return const AuthRepositoryException(
          type: AuthErrorType.invalidCredentials,
          message: 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
        );
      }

      if (lowerMessage.contains('invalid login credentials') ||
          lowerMessage.contains('invalid_credentials') ||
          lowerMessage.contains('email not confirmed')) {
        return const AuthRepositoryException(
          type: AuthErrorType.invalidCredentials,
          message: 'Email atau kata sandi tidak sesuai.',
        );
      }

      return AuthRepositoryException(
        type: AuthErrorType.server,
        message: isRegister
            ? 'Gagal mendaftarkan akun. Silakan coba lagi.'
            : 'Gagal memproses autentikasi. Silakan coba lagi.',
      );
    }

    return AuthRepositoryException(
      type: AuthErrorType.unknown,
      message: isRegister
          ? 'Terjadi kesalahan saat mendaftarkan akun.'
          : 'Terjadi kesalahan saat memproses autentikasi.',
    );
  }

  bool _isNetworkError(Object error) {
    return error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException ||
        error.runtimeType.toString() == 'ClientException';
  }
}