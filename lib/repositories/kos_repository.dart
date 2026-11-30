import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Kategori error repository agar error jaringan terpisah dari error lainnya.
enum KosErrorType {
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

/// Repository untuk membaca data kos publik dan milik pemilik dari `public.kos`.
class KosRepository {
  KosRepository({this._client});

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
      return const KosRepositoryException(
        type: KosErrorType.server,
        message: 'Gagal mengambil data kos dari server. Silakan coba lagi.',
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
      message: 'Terjadi kesalahan saat memuat data kos.',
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