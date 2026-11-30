
import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Provider untuk mengelola daftar dan detail kos publik.
class KosProvider extends ChangeNotifier {
  KosProvider({KosRepository? repository})
    : _repository = repository;
    
  final KosRepository? _repository;

  late final KosRepository _effectiveRepository =
      _repository ?? KosRepository();

  // State daftar kos.
  List<Kos> _kosList = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Kos> get kosList => _kosList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => !_isLoading && _errorMessage == null && _kosList.isEmpty;
  bool get hasError => !_isLoading && _errorMessage != null;

  /// Memuat daftar kos publik.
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

  // State detail kos, terpisah dari daftar.
  Kos? _kosDetail;
  bool _isLoadingDetail = false;
  String? _detailErrorMessage;
  String? _detailKosId;

  Kos? get kosDetail => _kosDetail;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get detailErrorMessage => _detailErrorMessage;
  bool get hasDetailError =>
      !_isLoadingDetail && _detailErrorMessage != null;

  /// Memuat detail kos berdasarkan ID.
  Future<void> loadKosDetail(String id) async {
    // Hindari permintaan berulang untuk ID yang sama saat loading.
    if (_isLoadingDetail && _detailKosId == id) {
      return;
    }

    _detailKosId = id;
    _kosDetail = null;
    _isLoadingDetail = true;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      final result = await _effectiveRepository.fetchKosById(id);

      // Abaikan hasil lama jika pengguna sudah membuka detail kos lain.
      if (_detailKosId != id) {
        return;
      }

      if (result == null) {
        _detailErrorMessage = 'Data kos tidak ditemukan.';
      } else {
        _kosDetail = result;
      }
    } on KosRepositoryException catch (error) {
      if (_detailKosId == id) {
        _detailErrorMessage = error.message;
      }
    } catch (_) {
      if (_detailKosId == id) {
        _detailErrorMessage = 'Terjadi kesalahan saat memuat detail kos.';
      }
    } finally {
      if (_detailKosId == id) {
        _isLoadingDetail = false;
        notifyListeners();
      }
    }
  }
}
