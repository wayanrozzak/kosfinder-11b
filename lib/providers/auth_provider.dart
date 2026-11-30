import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

/// Provider untuk mengelola status autentikasi email & password pemilik kos.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
    : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  String? _userId;
  String? _userEmail;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => !_isLoading && _errorMessage != null;
  String? get userId => _userId;
  String? get userEmail => _userEmail;
  bool get isAuthenticated => _userId != null && _userId!.isNotEmpty;

  /// Menyinkronkan sesi awal bila sudah ada pengguna aktif.
  void syncCurrentSession() {
    _userId = _repository.currentUserId;
    _userEmail = _repository.currentUserEmail;
    notifyListeners();
  }

  /// Menghapus pesan error aktif tanpa mengubah status login.
  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Mendaftarkan akun baru dengan [email] dan [password].
  Future<bool> register({
    required String email,
    required String password,
  }) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final registeredId = await _repository.register(
        email: email,
        password: password,
      );
      _userId = registeredId ?? _repository.currentUserId;
      _userEmail = _repository.currentUserEmail ??
          (_userId != null ? email.trim() : null);
      return true;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftarkan akun.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Masuk ke akun dengan [email] dan [password].
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final signedInId = await _repository.login(
        email: email,
        password: password,
      );
      _userId = signedInId ?? _repository.currentUserId;
      _userEmail = _repository.currentUserEmail ?? email.trim();
      return isAuthenticated;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk ke akun.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar dari sesi akun saat ini.
  Future<bool> logout() async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.logout();
      _userId = null;
      _userEmail = null;
      return true;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat keluar dari akun.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}