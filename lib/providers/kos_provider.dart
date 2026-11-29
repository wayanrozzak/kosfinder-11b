import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Provider untuk mengelola state daftar kos publik pada halaman beranda.
class KosProvider extends ChangeNotifier {
  KosProvider({this._repository});

  final KosRepository? _repository;
  late final KosRepository _effectiveRepository =
      _repository ?? KosRepository();

  List<Kos> _kosList = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Kos> get kosList => _kosList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => !_isLoading && _errorMessage == null && _kosList.isEmpty;
  bool get hasError => !_isLoading && _errorMessage != null;

  /// Memuat atau memuat ulang daftar kos publik dari [KosRepository].
  Future<void> loadKosList() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _kosList = await _effectiveRepository.fetchKosList();
    } on KosRepositoryException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat data kos.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
