import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Kategori error repository agar error jaringan dan izin RLS terpisah dari error lainnya.
enum KosErrorType {
  validation,
  permissionDenied,
  network,
  server,
  dataFormat,
  unknown,
}

/// Exception aman bagi pengguna yang dilempar oleh [KosRepository].
class KosRepositoryException implements Exception {
  const KosRepositoryException({
    required this.type,
    required this.message,
  });

  final KosErrorType type;
  final String message;

  @override
  String toString() => 'KosRepositoryException($type): $message';
}

/// Repository untuk membaca, menambah, mengubah, dan menghapus data kos di `public.kos`.
class KosRepository {
  KosRepository({this._client});

  static const String permissionDeniedMessage =
      'Anda tidak memiliki izin untuk melakukan tindakan ini';

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Mengambil daftar seluruh kos dari Supabase (terbaru lebih dulu).
  Future<List<Kos>> fetchKosList() async {
    try {
      final response = await _supabase
          .from('kos')
          .select()
          .order('created_at', ascending: false);

      return response.map<Kos>(Kos.fromMap).toList();
    } catch (error) {
      throw _mapException(error);
    }
  }

  /// Mengambil daftar kos milik pemilik berdasarkan [ownerId] (terbaru lebih dulu).
  Future<List<Kos>> fetchOwnerKos(String ownerId) async {
    final normalizedOwnerId = ownerId.trim();
    if (normalizedOwnerId.isEmpty) {
      return const [];
    }

    try {
      final response = await _supabase
          .from('kos')
          .select()
          .eq('owner_id', normalizedOwnerId)
          .order('created_at', ascending: false);

      return response.map<Kos>(Kos.fromMap).toList();
    } catch (error) {
      throw _mapException(error);
    }
  }

  /// Menambahkan data kos baru milik pemilik ke Supabase dan mengembalikan hasilnya.
  Future<Kos> addKos(Kos kos) async {
    final payload = _buildInsertPayload(kos);

    try {
      final inserted = await _supabase
          .from('kos')
          .insert(payload)
          .select()
          .maybeSingle();

      if (inserted != null) {
        return Kos.fromMap(inserted);
      }

      return _normalizedKos(kos);
    } catch (error) {
      throw _mapException(error);
    }
  }

  /// Mengubah data kos milik pemilik berdasarkan `kos.id` dan `kos.ownerId`.
  Future<Kos> updateKos(Kos kos) async {
    final id = kos.id.trim();
    if (id.isEmpty) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'ID kos tidak valid untuk diperbarui.',
      );
    }

    final payload = _buildUpdatePayload(kos);

    try {
      final updated = await _supabase
          .from('kos')
          .update(payload)
          .eq('id', id)
          .eq('owner_id', kos.ownerId.trim())
          .select()
          .maybeSingle();

      if (updated != null) {
        return Kos.fromMap(updated);
      }

      throw const KosRepositoryException(
        type: KosErrorType.permissionDenied,
        message: permissionDeniedMessage,
      );
    } catch (error) {
      throw _mapException(error);
    }
  }

  /// Menghapus data kos milik pemilik berdasarkan [kosId] dan [ownerId].
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  }) async {
    final normalizedKosId = kosId.trim();
    final normalizedOwnerId = ownerId.trim();

    if (normalizedKosId.isEmpty) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'ID kos tidak valid untuk dihapus.',
      );
    }

    if (normalizedOwnerId.isEmpty) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Sesi pemilik tidak valid. Silakan masuk kembali.',
      );
    }

    try {
      final deleted = await _supabase
          .from('kos')
          .delete()
          .eq('id', normalizedKosId)
          .eq('owner_id', normalizedOwnerId)
          .select('id');

      if (deleted.isEmpty) {
        throw const KosRepositoryException(
          type: KosErrorType.permissionDenied,
          message: permissionDeniedMessage,
        );
      }
    } catch (error) {
      throw _mapException(error);
    }
  }

  Kos _normalizedKos(Kos kos) {
    return Kos(
      id: kos.id.trim(),
      ownerId: kos.ownerId.trim(),
      namaKos: kos.namaKos.trim(),
      area: kos.area.trim(),
      alamat: kos.alamat.trim(),
      hargaPerBulan: kos.hargaPerBulan,
      jumlahKamar: kos.jumlahKamar,
      fasilitas: List<String>.unmodifiable(
        kos.fasilitas
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty),
      ),
      tipeKos: kos.tipeKos.trim(),
      kontakPemilik: kos.kontakPemilik.trim(),
      deskripsi: kos.deskripsi.trim(),
      createdAt: kos.createdAt,
      updatedAt: kos.updatedAt,
    );
  }

  Map<String, dynamic> _buildInsertPayload(Kos kos) {
    final payload = _buildUpdatePayload(kos);
    if (kos.id.trim().isNotEmpty) {
      payload['id'] = kos.id.trim();
    }
    return payload;
  }

  Map<String, dynamic> _buildUpdatePayload(Kos kos) {
    final ownerId = kos.ownerId.trim();
    final namaKos = kos.namaKos.trim();
    final area = kos.area.trim();
    final alamat = kos.alamat.trim();
    final tipeKos = kos.tipeKos.trim();
    final kontakPemilik = kos.kontakPemilik.trim();
    final deskripsi = kos.deskripsi.trim();
    final fasilitas = kos.fasilitas
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    if (ownerId.isEmpty) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Sesi pemilik tidak valid. Silakan masuk kembali.',
      );
    }

    if (namaKos.isEmpty || area.isEmpty || alamat.isEmpty) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Nama kos, area, dan alamat wajib diisi.',
      );
    }

    if (kos.hargaPerBulan <= 0) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Harga per bulan harus lebih dari 0.',
      );
    }

    if (kos.jumlahKamar < 0) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Jumlah kamar tidak boleh kurang dari 0.',
      );
    }

    if (tipeKos.isEmpty || kontakPemilik.isEmpty) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Tipe kos dan kontak pemilik wajib diisi.',
      );
    }

    return <String, dynamic>{
      'owner_id': ownerId,
      'nama_kos': namaKos,
      'area': area,
      'alamat': alamat,
      'harga_per_bulan': kos.hargaPerBulan,
      'jumlah_kamar': kos.jumlahKamar,
      'fasilitas': fasilitas,
      'tipe_kos': tipeKos,
      'kontak_pemilik': kontakPemilik,
      'deskripsi': deskripsi,
    };
  }

  /// Memfilter daftar [items] berdasarkan kata kunci nama/area, harga, dan fasilitas.
  List<Kos> filterKosList(
    List<Kos> items, {
    String searchQuery = '',
    int? minHarga,
    int? maxHarga,
    Set<String> selectedFacilities = const <String>{},
  }) {
    if (minHarga != null && maxHarga != null && minHarga > maxHarga) {
      throw ArgumentError(
        'Harga minimum ($minHarga) tidak boleh lebih besar dari harga maksimum ($maxHarga).',
      );
    }

    final normalizedQuery = searchQuery.trim().toLowerCase();
    final normalizedFacilities = selectedFacilities
        .map((facility) => facility.trim().toLowerCase())
        .where((facility) => facility.isNotEmpty)
        .toSet();

    return items.where((kos) {
      if (normalizedQuery.isNotEmpty) {
        final matchesNama = kos.namaKos.toLowerCase().contains(normalizedQuery);
        final matchesArea = kos.area.toLowerCase().contains(normalizedQuery);
        if (!matchesNama && !matchesArea) {
          return false;
        }
      }

      if (minHarga != null && kos.hargaPerBulan < minHarga) {
        return false;
      }

      if (maxHarga != null && kos.hargaPerBulan > maxHarga) {
        return false;
      }

      if (normalizedFacilities.isNotEmpty) {
        final kosFacilities = kos.fasilitas
            .map((facility) => facility.trim().toLowerCase())
            .toSet();
        final hasAllSelected = normalizedFacilities.every(
          kosFacilities.contains,
        );
        if (!hasAllSelected) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  /// Mengambil detail satu kos berdasarkan [id], atau `null` jika tidak ditemukan.
  Future<Kos?> fetchKosById(String id) async {
    try {
      final response = await _supabase
          .from('kos')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) {
        return null;
      }
      return Kos.fromMap(response);
    } catch (error) {
      throw _mapException(error);
    }
  }

  KosRepositoryException _mapException(Object error) {
    if (error is KosRepositoryException) {
      return error;
    }

    if (_isNetworkError(error)) {
      return const KosRepositoryException(
        type: KosErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }

    if (error is PostgrestException) {
      if (_isRlsPermissionError(error)) {
        return const KosRepositoryException(
          type: KosErrorType.permissionDenied,
          message: permissionDeniedMessage,
        );
      }
      return const KosRepositoryException(
        type: KosErrorType.server,
        message: 'Gagal memproses data kos di server. Silakan coba lagi.',
      );
    }

    if (error is FormatException || error is TypeError) {
      return const KosRepositoryException(
        type: KosErrorType.dataFormat,
        message: 'Data kos tidak dapat diproses karena format tidak sesuai.',
      );
    }

    return const KosRepositoryException(
      type: KosErrorType.unknown,
      message: 'Terjadi kesalahan saat memproses data kos.',
    );
  }

  bool _isRlsPermissionError(PostgrestException error) {
    final code = error.code?.trim().toUpperCase() ?? '';
    final message = error.message.toLowerCase();
    final details = (error.details ?? '').toString().toLowerCase();
    final combined = '$message $details';

    return code == '42501' ||
        code == 'PGRST301' ||
        combined.contains('row-level security') ||
        combined.contains('permission denied') ||
        combined.contains('policy');
  }

  bool _isNetworkError(Object error) {
    return error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException ||
        error.runtimeType.toString() == 'ClientException';
  }
}