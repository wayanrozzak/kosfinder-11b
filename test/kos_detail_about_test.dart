
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/about_screen.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';

class FakeKosRepository extends KosRepository {
  FakeKosRepository({
    this.kosList = const [],
    this.kosDetail,
    this.detailError,
  });

  final List<Kos> kosList;
  final Kos? kosDetail;
  final Exception? detailError;

  int detailCallCount = 0;

  @override
  Future<List<Kos>> fetchKosList() async {
    return kosList;
  }

  @override
  Future<Kos?> fetchKosById(String id) async {
    detailCallCount++;

    if (detailError != null) {
      throw detailError!;
    }

    return kosDetail;
  }
}

Kos createKos({
  int jumlahKamar = 3,
}) {
  return Kos(
    id: 'kos-001',
    ownerId: 'owner-001',
    namaKos: 'Kost Melati Indah',
    area: 'Singaraja',
    alamat: 'Jalan Melati Nomor 10',
    hargaPerBulan: 750000,
    jumlahKamar: jumlahKamar,
    fasilitas: const ['WiFi', 'Parkir'],
    tipeKos: 'Putra',
    kontakPemilik: '081234567890',
    deskripsi: 'Kos nyaman dan dekat kampus.',
  );
}

Widget createTestApp({
  required KosProvider provider,
  Widget home = const KosDetailScreen(kosId: 'kos-001'),
}) {
  return ChangeNotifierProvider<KosProvider>.value(
    value: provider,
    child: MaterialApp(
      home: home,
    ),
  );
}

void main() {
  group('KosDetailScreen', () {
    testWidgets('menampilkan seluruh atribut detail kos', (tester) async {
      final repository = FakeKosRepository(
        kosDetail: createKos(),
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(createTestApp(provider: provider));
      await tester.pumpAndSettle();

      expect(find.text('Kost Melati Indah'), findsOneWidget);
      expect(find.text('Singaraja'), findsOneWidget);
      expect(find.text('Jalan Melati Nomor 10'), findsOneWidget);
      expect(find.text('Rp750.000 / bulan'), findsOneWidget);
      expect(find.text('3 kamar tersedia'), findsOneWidget);
      expect(find.text('WiFi, Parkir'), findsOneWidget);
      expect(find.text('Putra'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('Kos nyaman dan dekat kampus.'), findsOneWidget);
    });

    testWidgets('menampilkan Penuh jika jumlah kamar nol', (tester) async {
      final repository = FakeKosRepository(
        kosDetail: createKos(jumlahKamar: 0),
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(createTestApp(provider: provider));
      await tester.pumpAndSettle();

      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('0 kamar tersedia'), findsNothing);
    });

    testWidgets('menampilkan error dan tombol coba lagi', (tester) async {
      final repository = FakeKosRepository(
        detailError: const KosRepositoryException(
          type: KosErrorType.network,
          message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
        ),
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(createTestApp(provider: provider));
      await tester.pumpAndSettle();

      expect(
        find.text('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(repository.detailCallCount, 2);
    });

    testWidgets('menampilkan pesan jika data tidak ditemukan', (
      tester,
    ) async {
      final repository = FakeKosRepository(kosDetail: null);
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(createTestApp(provider: provider));
      await tester.pumpAndSettle();

      expect(find.text('Data kos tidak ditemukan.'), findsOneWidget);
    });
  });

  group('AboutScreen', () {
    testWidgets('menampilkan identitas pengembang', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AboutScreen(),
        ),
      );

      expect(find.text('KosFinder'), findsOneWidget);
      expect(
        find.text('2415051111 - Wayan Muizul Rozzak'),
        findsOneWidget,
      );
      expect(find.text('Versi 1.0.0'), findsOneWidget);
    });
  });

  group('Navigasi KosFinder', () {
    testWidgets('kartu kos membuka halaman detail', (tester) async {
      final kos = createKos();
      final repository = FakeKosRepository(
        kosList: [kos],
        kosDetail: kos,
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(
        createTestApp(
          provider: provider,
          home: const KosListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kost Melati Indah').first);
      await tester.pumpAndSettle();

      expect(find.text('Detail Kos'), findsOneWidget);
      expect(find.text('Jalan Melati Nomor 10'), findsOneWidget);
    });

    testWidgets('tombol About membuka halaman informasi', (tester) async {
      final repository = FakeKosRepository();
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(
        createTestApp(
          provider: provider,
          home: const KosListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tentang Aplikasi'));
      await tester.pumpAndSettle();

      expect(find.text('Tentang Aplikasi'), findsOneWidget);
      expect(
        find.text('2415051111 - Wayan Muizul Rozzak'),
        findsOneWidget,
      );
    });
  });
}

