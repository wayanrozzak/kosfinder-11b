import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeOwnerKosDeleteRepository extends KosRepository {
  _FakeOwnerKosDeleteRepository({
    this.initialItems = const [],
    this.shouldFailNetwork = false,
    this.shouldDenyPermission = false,
  });

  final List<Kos> initialItems;
  final bool shouldFailNetwork;
  final bool shouldDenyPermission;
  final List<String> deletedIds = <String>[];

  @override
  Future<List<Kos>> fetchOwnerKos(String ownerId) async {
    return initialItems.where((kos) => kos.ownerId == ownerId).toList();
  }

  @override
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  }) async {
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

    deletedIds.add(kosId);
  }
}

void main() {
  const kosOne = Kos(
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

  const kosTwo = Kos(
    id: 'kos-2',
    ownerId: 'owner-a',
    namaKos: 'Kost Kenanga Asri',
    area: 'Singaraja',
    alamat: 'Jl. Kenanga No. 5',
    hargaPerBulan: 800000,
    jumlahKamar: 2,
    fasilitas: ['WiFi', 'Parkir'],
    tipeKos: 'Putri',
    kontakPemilik: '081234567891',
    deskripsi: 'Tenang dan bersih',
  );

  group('T12 Hapus Kos Pemilik & Deteksi RLS (US04-AC2, US04-AC3)', () {
    test('menghapus kos milik sendiri dan memperbarui state daftar pemilik',
        () async {
      final repo = _FakeOwnerKosDeleteRepository(
        initialItems: const [kosOne, kosTwo],
      );
      final provider = KosProvider(repository: repo);
      await provider.loadOwnerKos('owner-a');

      final deleted = await provider.deleteKos(
        kosId: 'kos-1',
        ownerId: 'owner-a',
      );

      expect(deleted, isTrue);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isFalse);
      expect(repo.deletedIds, equals(['kos-1']));
      expect(provider.ownerKosList.length, equals(1));
      expect(provider.ownerKosList.first.id, equals('kos-2'));
    });

    test('menampilkan pesan izin RLS saat DELETE ditolak', () async {
      final repo = _FakeOwnerKosDeleteRepository(
        initialItems: const [kosOne],
        shouldDenyPermission: true,
      );
      final provider = KosProvider(repository: repo);
      await provider.loadOwnerKos('owner-a');

      final deleted = await provider.deleteKos(
        kosId: 'kos-1',
        ownerId: 'owner-a',
      );

      expect(deleted, isFalse);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isTrue);
      expect(
        provider.submitErrorMessage,
        equals('Anda tidak memiliki izin untuk melakukan tindakan ini'),
      );
      expect(provider.ownerKosList.length, equals(1));
      expect(provider.ownerKosList.first.id, equals('kos-1'));
    });

    test('menangani error koneksi saat hapus kos tanpa merusak state', () async {
      final repo = _FakeOwnerKosDeleteRepository(
        initialItems: const [kosOne],
        shouldFailNetwork: true,
      );
      final provider = KosProvider(repository: repo);
      await provider.loadOwnerKos('owner-a');

      final deleted = await provider.deleteKos(
        kosId: 'kos-1',
        ownerId: 'owner-a',
      );

      expect(deleted, isFalse);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isTrue);
      expect(
        provider.submitErrorMessage,
        equals('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
      );
      expect(provider.ownerKosList.length, equals(1));
      expect(provider.ownerKosList.first.id, equals('kos-1'));
    });
  });
}