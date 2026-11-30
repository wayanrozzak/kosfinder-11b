import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeKosRepository extends KosRepository {
  _FakeKosRepository(this._items);

  final List<Kos> _items;

  @override
  Future<List<Kos>> fetchKosList() async {
    return _items;
  }
}

Kos _sampleKos({
  required String id,
  required String namaKos,
  required String area,
  required int hargaPerBulan,
  required List<String> fasilitas,
  int jumlahKamar = 3,
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    namaKos: namaKos,
    area: area,
    alamat: 'Alamat $namaKos',
    hargaPerBulan: hargaPerBulan,
    jumlahKamar: jumlahKamar,
    fasilitas: fasilitas,
    tipeKos: 'Campur',
    kontakPemilik: '081234567890',
    deskripsi: 'Deskripsi $namaKos',
  );
}

void main() {
  final sampleData = <Kos>[
    _sampleKos(
      id: '1',
      namaKos: 'Kost Melati Indah',
      area: 'Singaraja',
      hargaPerBulan: 750000,
      fasilitas: const ['WiFi', 'Parkir'],
    ),
    _sampleKos(
      id: '2',
      namaKos: 'Kost Mawar Residence',
      area: 'Denpasar',
      hargaPerBulan: 1200000,
      fasilitas: const ['WiFi', 'AC', 'Kamar Mandi Dalam', 'Parkir'],
    ),
    _sampleKos(
      id: '3',
      namaKos: 'Kost Bali Asri',
      area: 'Singaraja',
      hargaPerBulan: 600000,
      fasilitas: const ['WiFi'],
      jumlahKamar: 0,
    ),
  ];

  group('T05 Pencarian dan Filter Kos (US02)', () {
    test('US02-AC1: pencarian nama/area case-insensitive menghasilkan hasil sama',
        () async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await provider.loadKosList();

      provider.setSearchQuery('singaraja');
      final lowerIds = provider.kosList.map((e) => e.id).toList();

      provider.setSearchQuery('Singaraja');
      final titleIds = provider.kosList.map((e) => e.id).toList();

      expect(lowerIds, equals(['1', '3']));
      expect(titleIds, equals(lowerIds));
    });

    test('US02-AC2: 4 kondisi filter harga (min-only, max-only, min-max, kosong)',
        () async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await provider.loadKosList();

      // 1. Min-only
      provider.setPriceFilter(minHarga: 750000, maxHarga: null);
      expect(provider.kosList.map((e) => e.id).toList(), equals(['1', '2']));

      // 2. Max-only
      provider.setPriceFilter(minHarga: null, maxHarga: 750000);
      expect(provider.kosList.map((e) => e.id).toList(), equals(['1', '3']));

      // 3. Min dan max valid
      provider.setPriceFilter(minHarga: 700000, maxHarga: 1200000);
      expect(provider.kosList.map((e) => e.id).toList(), equals(['1', '2']));

      // 4. Keduanya kosong (tanpa batas harga)
      provider.setPriceFilter(minHarga: null, maxHarga: null);
      expect(
        provider.kosList.map((e) => e.id).toList(),
        equals(['1', '2', '3']),
      );
    });

    test('US02-AC2: filter 4 fasilitas tetap menyaring kos yang sesuai', () async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await provider.loadKosList();

      provider.toggleFacility('AC');
      expect(provider.kosList.map((e) => e.id).toList(), equals(['2']));

      provider.toggleFacility('WiFi');
      expect(provider.kosList.map((e) => e.id).toList(), equals(['2']));

      provider.resetFilters();
      provider.toggleFacility('Kamar Mandi Dalam');
      expect(provider.kosList.map((e) => e.id).toList(), equals(['2']));

      provider.resetFilters();
      provider.toggleFacility('Parkir');
      expect(provider.kosList.map((e) => e.id).toList(), equals(['1', '2']));
    });

    test('US02-AC3: hasil kosong menampilkan kosList kosong dan isEmpty true',
        () async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await provider.loadKosList();

      provider.setSearchQuery('tidak-ada-di-mana-pun');
      expect(provider.kosList, isEmpty);
      expect(provider.isEmpty, isTrue);
    });

    test('US02-AC4: harga minimum lebih besar dari maksimum memicu error validasi',
        () async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await provider.loadKosList();

      provider.setPriceFilter(minHarga: 2500000, maxHarga: 1000000);
      expect(provider.hasFilterValidationError, isTrue);
      expect(provider.filterValidationError, isNotNull);
      expect(provider.kosList, isEmpty);
    });
  });
}