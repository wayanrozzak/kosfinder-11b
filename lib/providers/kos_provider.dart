import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Provider untuk mengelola daftar, pencarian/filter, dan detail kos publik.
class KosProvider extends ChangeNotifier {
  KosProvider({KosRepository? repository}) : _repository = repository;

  static const List<String> availableFacilities = <String>[
    'WiFi',
    'AC',
    'Kamar Mandi Dalam',
    'Parkir',
  ];

  final KosRepository? _repository;

  late final KosRepository _effectiveRepository =
      _repository ?? KosRepository();

  // Sumber data mentah dari repository dan hasil setelah pencarian/filter.
  List<Kos> _allKosList = const [];
  List<Kos> _kosList = const [];
  bool _isLoading = false;
  String? _errorMessage;

  // State pencarian dan filter.
  String _searchQuery = '';
  int? _minHarga;
  int? _maxHarga;
  Set<String> _selectedFacilities = <String>{};
  String? _filterValidationError;

  List<Kos> get kosList => _kosList;
  bool get hasSourceData => _allKosList.isNotEmpty;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  int? get minHarga => _minHarga;
  int? get maxHarga => _maxHarga;
  Set<String> get selectedFacilities =>
      Set<String>.unmodifiable(_selectedFacilities);
  String? get filterValidationError => _filterValidationError;
  bool get hasFilterValidationError => _filterValidationError != null;
  bool get isEmpty =>
      !_isLoading &&
      _errorMessage == null &&
      _filterValidationError == null &&
      _kosList.isEmpty;
  bool get hasError => !_isLoading && _errorMessage != null;

  /// Memuat daftar kos publik dari repository lalu menerapkan filter aktif.
  Future<void> loadKosList() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _allKosList = await _effectiveRepository.fetchKosList();
      _applyFilters();
    } on KosRepositoryException catch (error) {
      _errorMessage = error.message;
      _kosList = const [];
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat data kos.';
      _kosList = const [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengatur kata kunci pencarian nama kos atau area (case-insensitive).
  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  /// Mengatur batas harga minimum, maksimum, atau keduanya (`null` berarti kosong).
  void setPriceFilter({int? minHarga, int? maxHarga}) {
    _minHarga = minHarga;
    _maxHarga = maxHarga;
    _applyFilters();
    notifyListeners();
  }

  /// Mengubah status aktif salah satu fasilitas dari opsi tetap.
  void toggleFacility(String facility) {
    final updated = Set<String>.from(_selectedFacilities);
    if (updated.contains(facility)) {
      updated.remove(facility);
    } else {
      updated.add(facility);
    }
    _selectedFacilities = updated;
    _applyFilters();
    notifyListeners();
  }

  /// Mengatur ulang seluruh pencarian dan filter ke kondisi awal.
  void resetFilters() {
    _searchQuery = '';
    _minHarga = null;
    _maxHarga = null;
    _selectedFacilities = <String>{};
    _filterValidationError = null;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    if (_minHarga != null && _maxHarga != null && _minHarga! > _maxHarga!) {
      _filterValidationError =
          'Harga minimum tidak boleh lebih besar dari harga maksimum.';
      _kosList = const [];
      return;
    }

    _filterValidationError = null;
    try {
      _kosList = _effectiveRepository.filterKosList(
        _allKosList,
        searchQuery: _searchQuery,
        minHarga: _minHarga,
        maxHarga: _maxHarga,
        selectedFacilities: _selectedFacilities,
      );
    } on ArgumentError {
      _filterValidationError =
          'Harga minimum tidak boleh lebih besar dari harga maksimum.';
      _kosList = const [];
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