import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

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
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    namaKos: namaKos,
    area: area,
    alamat: 'Alamat $namaKos',
    hargaPerBulan: hargaPerBulan,
    jumlahKamar: 2,
    fasilitas: fasilitas,
    tipeKos: 'Campur',
    kontakPemilik: '081234567890',
    deskripsi: 'Deskripsi $namaKos',
  );
}

Widget _buildTestApp(KosProvider provider) {
  return ChangeNotifierProvider<KosProvider>.value(
    value: provider,
    child: const MaterialApp(
      home: KosListScreen(),
    ),
  );
}

void main() {
  final sampleData = <Kos>[
    _sampleKos(
      id: '1',
      namaKos: 'Kost Melati Indah',
      area: 'Singaraja',
      hargaPerBulan: 900000,
      fasilitas: const ['WiFi', 'Parkir'],
    ),
    _sampleKos(
      id: '2',
      namaKos: 'Kost Mawar Residence',
      area: 'Denpasar',
      hargaPerBulan: 2500000,
      fasilitas: const ['WiFi', 'AC', 'Kamar Mandi Dalam', 'Parkir'],
    ),
    _sampleKos(
      id: '3',
      namaKos: 'Kost Bali Asri',
      area: 'Singaraja',
      hargaPerBulan: 600000,
      fasilitas: const ['WiFi'],
    ),
  ];

  group('T06 UI Pencarian & Filter KosListScreen (US02)', () {
    testWidgets('US02-AC1: cari singaraja dan Singaraja menampilkan hasil sama',
        (tester) async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      final searchField = find.widgetWithText(
        TextField,
        'Cari nama kos atau area',
      );

      await tester.enterText(searchField, 'singaraja');
      await tester.pumpAndSettle();
      expect(find.text('Kost Melati Indah'), findsOneWidget);
      expect(find.text('Kost Bali Asri'), findsOneWidget);
      expect(find.text('Kost Mawar Residence'), findsNothing);

      await tester.enterText(searchField, 'Singaraja');
      await tester.pumpAndSettle();
      expect(find.text('Kost Melati Indah'), findsOneWidget);
      expect(find.text('Kost Bali Asri'), findsOneWidget);
      expect(find.text('Kost Mawar Residence'), findsNothing);
    });

    testWidgets('US02-AC2: filter harga maks dan 4 fasilitas tetap berfungsi',
        (tester) async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      final maxField = find.widgetWithText(TextField, 'Harga Maks (Rp)');
      await tester.enterText(maxField, '2000000');
      await tester.pumpAndSettle();
      expect(find.text('Kost Melati Indah'), findsOneWidget);
      expect(find.text('Kost Bali Asri'), findsOneWidget);
      expect(find.text('Kost Mawar Residence'), findsNothing);

      await tester.enterText(maxField, '');
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChip, 'AC'));
      await tester.pumpAndSettle();
      expect(find.text('Kost Mawar Residence'), findsOneWidget);
      expect(find.text('Kost Melati Indah'), findsNothing);
      expect(find.text('Kost Bali Asri'), findsNothing);
    });

    testWidgets('US02-AC3: menampilkan pesan Kos tidak ditemukan saat nihil',
        (tester) async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      final searchField = find.widgetWithText(
        TextField,
        'Cari nama kos atau area',
      );
      await tester.enterText(searchField, 'keyword_tidak_ada');
      await tester.pumpAndSettle();

      expect(find.text('Kos tidak ditemukan'), findsOneWidget);
    });

    testWidgets(
        'US02-AC4: menampilkan pesan validasi saat harga min lebih besar dari maks',
        (tester) async {
      final provider = KosProvider(repository: _FakeKosRepository(sampleData));
      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      final minField = find.widgetWithText(TextField, 'Harga Min (Rp)');
      final maxField = find.widgetWithText(TextField, 'Harga Maks (Rp)');

      await tester.enterText(minField, '2500000');
      await tester.enterText(maxField, '1000000');
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Harga minimum tidak boleh lebih besar dari harga maksimum.',
        ),
        findsOneWidget,
      );
    });
  });
}