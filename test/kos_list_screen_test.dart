import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

Kos _sampleKos({
  String id = 'kos-1',
  String namaKos = 'Kos Melati',
  String area = 'Singaraja',
  int hargaPerBulan = 900000,
  int jumlahKamar = 3,
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    namaKos: namaKos,
    area: area,
    alamat: 'Jl. Ahmad Yani No. 10',
    hargaPerBulan: hargaPerBulan,
    jumlahKamar: jumlahKamar,
    fasilitas: const ['WiFi', 'AC'],
    tipeKos: 'Campur',
    kontakPemilik: '081234567890',
    deskripsi: 'Dekat kampus dan nyaman.',
  );
}

class FakeKosRepository extends KosRepository {
  FakeKosRepository({required this.onFetchKosList});

  Future<List<Kos>> Function() onFetchKosList;
  int callCount = 0;

  @override
  Future<List<Kos>> fetchKosList() {
    callCount++;
    return onFetchKosList();
  }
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
  group('KosProvider', () {
    test('loadKosList mengubah state loading dan mengisi daftar kos', () async {
      final completer = Completer<List<Kos>>();
      final repository = FakeKosRepository(
        onFetchKosList: () => completer.future,
      );
      final provider = KosProvider(repository: repository);

      expect(provider.isLoading, isFalse);
      expect(provider.kosList, isEmpty);

      final future = provider.loadKosList();
      expect(provider.isLoading, isTrue);
      expect(provider.errorMessage, isNull);

      completer.complete([
        _sampleKos(id: 'kos-1', namaKos: 'Kos Melati'),
        _sampleKos(id: 'kos-2', namaKos: 'Kos Mawar', hargaPerBulan: 1200000),
      ]);
      await future;

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.isEmpty, isFalse);
      expect(provider.kosList, hasLength(2));
      expect(provider.kosList[0].namaKos, 'Kos Melati');
    });

    test('loadKosList menangani hasil kosong tanpa error', () async {
      final repository = FakeKosRepository(
        onFetchKosList: () async => const [],
      );
      final provider = KosProvider(repository: repository);

      await provider.loadKosList();

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.isEmpty, isTrue);
      expect(provider.kosList, isEmpty);
    });

    test(
        'loadKosList menyimpan pesan error jaringan dan pulih saat dipanggil ulang',
        () async {
      var shouldFail = true;
      final repository = FakeKosRepository(
        onFetchKosList: () async {
          if (shouldFail) {
            throw const KosRepositoryException(
              type: KosErrorType.network,
              message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
            );
          }
          return [_sampleKos()];
        },
      );
      final provider = KosProvider(repository: repository);

      await provider.loadKosList();

      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isTrue);
      expect(
        provider.errorMessage,
        'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );

      shouldFail = false;
      await provider.loadKosList();

      expect(provider.hasError, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.kosList, hasLength(1));
      expect(repository.callCount, 2);
    });

    test(
        'loadKosList mencegah pemanggilan tumpang tindih saat masih loading',
        () async {
      final completer = Completer<List<Kos>>();
      final repository = FakeKosRepository(
        onFetchKosList: () => completer.future,
      );
      final provider = KosProvider(repository: repository);

      final firstCall = provider.loadKosList();
      final secondCall = provider.loadKosList();

      expect(repository.callCount, 1);

      completer.complete([_sampleKos()]);
      await Future.wait([firstCall, secondCall]);

      expect(repository.callCount, 1);
      expect(provider.isLoading, isFalse);
      expect(provider.kosList, hasLength(1));
    });

    test(
        'loadKosList menangani error non-KosRepositoryException dengan aman tanpa membocorkan detail internal',
        () async {
      final repository = FakeKosRepository(
        onFetchKosList: () async {
          throw StateError('Internal secret stack detail');
        },
      );
      final provider = KosProvider(repository: repository);

      await provider.loadKosList();

      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isTrue);
      expect(
        provider.errorMessage,
        'Terjadi kesalahan saat memuat data kos.',
      );
    });
  });

  group('KosListScreen', () {
    testWidgets('menampilkan indikator loading saat data sedang dimuat',
        (WidgetTester tester) async {
      final completer = Completer<List<Kos>>();
      final repository = FakeKosRepository(
        onFetchKosList: () => completer.future,
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const []);
      await tester.pumpAndSettle();
    });

    testWidgets('menampilkan kartu kos dengan nama, area, dan harga/bulan',
        (WidgetTester tester) async {
      final repository = FakeKosRepository(
        onFetchKosList: () async => [
          _sampleKos(
            id: 'kos-1',
            namaKos: 'Kos Melati',
            area: 'Singaraja',
            hargaPerBulan: 900000,
          ),
          _sampleKos(
            id: 'kos-2',
            namaKos: 'Kos Anggrek',
            area: 'Banyuning',
            hargaPerBulan: 2500000,
          ),
        ],
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      expect(repository.callCount, 1);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Singaraja'), findsOneWidget);
      expect(find.text('Rp900.000 / bulan'), findsOneWidget);

      expect(find.text('Kos Anggrek'), findsOneWidget);
      expect(find.text('Banyuning'), findsOneWidget);
      expect(find.text('Rp2.500.000 / bulan'), findsOneWidget);
    });

    testWidgets('menampilkan pesan kosong saat belum ada data kos',
        (WidgetTester tester) async {
      final repository = FakeKosRepository(
        onFetchKosList: () async => const [],
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      expect(repository.callCount, 1);
      expect(find.text('Belum ada data kos tersedia'), findsOneWidget);
    });

    testWidgets(
        'menampilkan pesan error dan tombol Coba Lagi lalu memuat ulang saat ditekan',
        (WidgetTester tester) async {
      var shouldFail = true;
      final repository = FakeKosRepository(
        onFetchKosList: () async {
          if (shouldFail) {
            throw const KosRepositoryException(
              type: KosErrorType.network,
              message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
            );
          }
          return [_sampleKos(namaKos: 'Kos Melati')];
        },
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      expect(repository.callCount, 1);
      expect(
        find.text('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(repository.callCount, 2);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);
    });

    testWidgets('pull-to-refresh memanggil ulang fetchKosList dan memperbarui daftar',
        (WidgetTester tester) async {
      var refreshCount = 0;
      final repository = FakeKosRepository(
        onFetchKosList: () async {
          refreshCount++;
          if (refreshCount == 1) {
            return [_sampleKos(namaKos: 'Kos Lama')];
          }
          return [_sampleKos(namaKos: 'Kos Baru')];
        },
      );
      final provider = KosProvider(repository: repository);

      await tester.pumpWidget(_buildTestApp(provider));
      await tester.pumpAndSettle();

      expect(repository.callCount, 1);
      expect(find.text('Kos Lama'), findsOneWidget);

      await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();

      expect(repository.callCount, 2);
      expect(find.text('Kos Baru'), findsOneWidget);
    });
  });
}
