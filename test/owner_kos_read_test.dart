import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeOwnerKosRepository extends KosRepository {
  _FakeOwnerKosRepository({
    this.items = const [],
    this.shouldFailNetwork = false,
  });

  final List<Kos> items;
  final bool shouldFailNetwork;
  String? lastQueriedOwnerId;

  @override
  Future<List<Kos>> fetchOwnerKos(String ownerId) async {
    lastQueriedOwnerId = ownerId;
    if (shouldFailNetwork) {
      throw const KosRepositoryException(
        type: KosErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }
    return items.where((kos) => kos.ownerId == ownerId).toList();
  }
}

void main() {
  const sampleItems = <Kos>[
    Kos(
      id: 'k1',
      ownerId: 'owner-a',
      namaKos: 'Kost Melati A',
      area: 'Singaraja',
      alamat: 'Jl. Melati 1',
      hargaPerBulan: 750000,
      jumlahKamar: 5,
      fasilitas: ['WiFi'],
      tipeKos: 'Campur',
      kontakPemilik: '0811111111',
      deskripsi: 'Kos pemilik A',
    ),
    Kos(
      id: 'k2',
      ownerId: 'owner-b',
      namaKos: 'Kost Mawar B',
      area: 'Denpasar',
      alamat: 'Jl. Mawar 2',
      hargaPerBulan: 1200000,
      jumlahKamar: 3,
      fasilitas: ['WiFi', 'AC'],
      tipeKos: 'Putri',
      kontakPemilik: '0822222222',
      deskripsi: 'Kos pemilik B',
    ),
  ];

  group('T09 Baca Daftar Kos Pemilik (US03-AC1)', () {
    test('memfilter daftar kos berdasarkan owner_id pengguna aktif', () async {
      final repo = _FakeOwnerKosRepository(items: sampleItems);
      final provider = KosProvider(repository: repo);

      await provider.loadOwnerKos('owner-a');

      expect(repo.lastQueriedOwnerId, equals('owner-a'));
      expect(provider.isLoadingOwnerKos, isFalse);
      expect(provider.hasOwnerError, isFalse);
      expect(provider.ownerKosList.length, equals(1));
      expect(provider.ownerKosList.first.namaKos, equals('Kost Melati A'));
      expect(provider.ownerKosList.first.ownerId, equals('owner-a'));
    });

    test('menangani kondisi daftar kos pemilik kosong dan clearOwnerKos',
        () async {
      final repo = _FakeOwnerKosRepository(items: sampleItems);
      final provider = KosProvider(repository: repo);

      await provider.loadOwnerKos('owner-tanpa-kos');

      expect(provider.hasOwnerError, isFalse);
      expect(provider.isOwnerListEmpty, isTrue);
      expect(provider.ownerKosList, isEmpty);

      // Saat ownerId null/kosong, state dibersihkan tanpa memanggil query jaringan.
      await provider.loadOwnerKos('owner-a');
      expect(provider.ownerKosList, isNotEmpty);

      provider.clearOwnerKos();
      expect(provider.ownerKosList, isEmpty);
      expect(provider.isOwnerListEmpty, isTrue);
    });

    test('menangani error jaringan saat memuat daftar kos pemilik', () async {
      final repo = _FakeOwnerKosRepository(shouldFailNetwork: true);
      final provider = KosProvider(repository: repo);

      await provider.loadOwnerKos('owner-a');

      expect(provider.isLoadingOwnerKos, isFalse);
      expect(provider.hasOwnerError, isTrue);
      expect(
        provider.ownerErrorMessage,
        equals('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
      );
      expect(provider.ownerKosList, isEmpty);
    });
  });
}