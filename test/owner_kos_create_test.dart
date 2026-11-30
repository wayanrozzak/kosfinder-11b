import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeOwnerKosCreateRepository extends KosRepository {
  _FakeOwnerKosCreateRepository({
    this.shouldFailNetwork = false,
  });

  final bool shouldFailNetwork;
  final List<Kos> insertedItems = <Kos>[];

  @override
  Future<Kos> addKos(Kos kos) async {
    if (shouldFailNetwork) {
      throw const KosRepositoryException(
        type: KosErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }

    final created = Kos(
      id: kos.id.isEmpty ? 'kos-baru-1' : kos.id,
      ownerId: kos.ownerId,
      namaKos: kos.namaKos,
      area: kos.area,
      alamat: kos.alamat,
      hargaPerBulan: kos.hargaPerBulan,
      jumlahKamar: kos.jumlahKamar,
      fasilitas: kos.fasilitas,
      tipeKos: kos.tipeKos,
      kontakPemilik: kos.kontakPemilik,
      deskripsi: kos.deskripsi,
    );
    insertedItems.add(created);
    return created;
  }
}

void main() {
  const newKosInput = Kos(
    id: 'kos-baru-1',
    ownerId: 'owner-a',
    namaKos: 'Kost Cendrawasih',
    area: 'Singaraja',
    alamat: 'Jl. Cendrawasih No. 8',
    hargaPerBulan: 850000,
    jumlahKamar: 6,
    fasilitas: ['WiFi', 'AC'],
    tipeKos: 'Putra',
    kontakPemilik: '081234567899',
    deskripsi: 'Dekat kampus utama',
  );

  group('T10 Tambah Kos Pemilik (US04-AC1)', () {
    test('menyimpan kos baru valid ke repository dan state daftar pemilik',
        () async {
      final repo = _FakeOwnerKosCreateRepository();
      final provider = KosProvider(repository: repo);

      final saved = await provider.addKos(newKosInput);

      expect(saved, isTrue);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isFalse);
      expect(repo.insertedItems.length, equals(1));
      expect(repo.insertedItems.first.namaKos, equals('Kost Cendrawasih'));
      expect(provider.ownerKosList.length, equals(1));
      expect(provider.ownerKosList.first.id, equals('kos-baru-1'));
      expect(provider.ownerKosList.first.ownerId, equals('owner-a'));
    });

    test('menangani error jaringan saat tambah kos tanpa merusak state',
        () async {
      final repo = _FakeOwnerKosCreateRepository(shouldFailNetwork: true);
      final provider = KosProvider(repository: repo);

      final saved = await provider.addKos(newKosInput);

      expect(saved, isFalse);
      expect(provider.isSubmittingKos, isFalse);
      expect(provider.hasSubmitError, isTrue);
      expect(
        provider.submitErrorMessage,
        equals('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
      );
      expect(repo.insertedItems, isEmpty);
      expect(provider.ownerKosList, isEmpty);
    });
  });
}