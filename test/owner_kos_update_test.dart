import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeOwnerKosUpdateRepository extends KosRepository {
  _FakeOwnerKosUpdateRepository({
    this.initialItems = const [],
    this.shouldFailNetwork = false,
    this.shouldDenyPermission = false,
  });

  final List<Kos> initialItems;
  final bool shouldFailNetwork;
  final bool shouldDenyPermission;
  final List<Kos> updatedItems = <Kos>[];

  @override
  Future<List<Kos>> fetchOwnerKos(String ownerId) async {
    return initialItems.where((kos) => kos.ownerId == ownerId).toList();
  }

  @override
  Future<Kos> updateKos(Kos kos) async {
    if (shouldFailNetwork) {
      throw const KosRepositoryException(
        type: KosErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }

    if (shouldDenyPermission) {
      throw const KosRepositoryException(
        type: KosErrorType.permissionDenied,
        message: KosRepository.permissionDeniedMessage,
      );
    }

    if (kos.jumlahKamar < 0) {
      throw const KosRepositoryException(
        type: KosErrorType.validation,
        message: 'Jumlah kamar tidak boleh kurang dari 0.',
      );
    }

    updatedItems.add(kos);
    return kos;
  }
}

void main() {
  const originalKos = Kos(
    id: 'kos-1',
    ownerId: 'owner-a',
    namaKos: 'Kost Melati Indah',
    area: 'Singaraja',
    alamat: 'Jl. Melati No. 10',
    hargaPerBulan: 750000,
    jumlahKamar: 4,
    fasilitas: ['WiFi'],
    tipeKos: 'Campur',
    kontakPemilik: '081234567890',
    deskripsi: 'Nyaman dekat kampus',
  );

  group('T11 Ubah Kos Pemilik & Deteksi RLS (US04-AC2, US04-AC3)', () {
    test(
        'mengubah data kos valid termasuk jumlahKamar menjadi 0 (penuh) dan memperbarui state',
        () async {
      final repo = _FakeOwnerKosUpdateRepository(
        initialItems: const [originalKos],
      );
      final provider = KosProvider(repository: repo);
      await provider.loadOwnerKos('owner-a');

      final updatedInput = Kos(
        id: originalKos.id,
        ownerId: originalKos.ownerId,
        namaKos: 'Kost Melati Renovasi',
        area: originalKos.area,
        alamat: originalKos.alamat,
        hargaPerBulan: 900000,
        jumlahKamar: 0,
        fasilitas: const ['WiFi', 'AC'],
        tipeKos: originalKos.tipeKos,
        kontakPemilik: originalKos.kontakPemilik,
        deskripsi: 'Kamar penuh',
      );

      final saved = await provider.updateKos(updatedInput);

      expect(saved, isTrue);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isFalse);
      expect(repo.updatedItems.length, equals(1));
      expect(provider.ownerKosList.first.namaKos, equals('Kost Melati Renovasi'));
      expect(provider.ownerKosList.first.hargaPerBulan, equals(900000));
      expect(provider.ownerKosList.first.jumlahKamar, equals(0));
      expect(provider.ownerKosList.first.isPenuh, isTrue);
    });

    test('menampilkan pesan izin RLS saat UPDATE ditolak', () async {
      final repo = _FakeOwnerKosUpdateRepository(
        initialItems: const [originalKos],
        shouldDenyPermission: true,
      );
      final provider = KosProvider(repository: repo);
      await provider.loadOwnerKos('owner-a');

      final updatedInput = Kos(
        id: originalKos.id,
        ownerId: originalKos.ownerId,
        namaKos: 'Kost Melati Ubah Ditolak',
        area: originalKos.area,
        alamat: originalKos.alamat,
        hargaPerBulan: 800000,
        jumlahKamar: 2,
        fasilitas: originalKos.fasilitas,
        tipeKos: originalKos.tipeKos,
        kontakPemilik: originalKos.kontakPemilik,
        deskripsi: originalKos.deskripsi,
      );

      final saved = await provider.updateKos(updatedInput);

      expect(saved, isFalse);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isTrue);
      expect(
        provider.submitErrorMessage,
        equals('Anda tidak memiliki izin untuk melakukan tindakan ini'),
      );
      expect(provider.ownerKosList.first.namaKos, equals('Kost Melati Indah'));
    });

    test('menangani error koneksi saat ubah kos tanpa merusak state', () async {
      final repo = _FakeOwnerKosUpdateRepository(
        initialItems: const [originalKos],
        shouldFailNetwork: true,
      );
      final provider = KosProvider(repository: repo);
      await provider.loadOwnerKos('owner-a');

      final updatedInput = Kos(
        id: originalKos.id,
        ownerId: originalKos.ownerId,
        namaKos: 'Kost Melati Offline',
        area: originalKos.area,
        alamat: originalKos.alamat,
        hargaPerBulan: 800000,
        jumlahKamar: 2,
        fasilitas: originalKos.fasilitas,
        tipeKos: originalKos.tipeKos,
        kontakPemilik: originalKos.kontakPemilik,
        deskripsi: originalKos.deskripsi,
      );

      final saved = await provider.updateKos(updatedInput);

      expect(saved, isFalse);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isTrue);
      expect(
        provider.submitErrorMessage,
        equals('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
      );
      expect(provider.ownerKosList.first.namaKos, equals('Kost Melati Indah'));
    });
  });
}