import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:provider/provider.dart';

class _FakeFormKosRepository extends KosRepository {
  _FakeFormKosRepository({this.shouldFailNetwork = false});

  final bool shouldFailNetwork;
  final List<Kos> addedItems = <Kos>[];
  final List<Kos> updatedItems = <Kos>[];

  @override
  Future<Kos> addKos(Kos kos) async {
    if (shouldFailNetwork) {
      throw const KosRepositoryException(
        type: KosErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }
    final created = Kos(
      id: 'new-kos-1',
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
    addedItems.add(created);
    return created;
  }

  @override
  Future<Kos> updateKos(Kos kos) async {
    if (shouldFailNetwork) {
      throw const KosRepositoryException(
        type: KosErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }
    updatedItems.add(kos);
    return kos;
  }
}

void main() {
  const existingKos = Kos(
    id: 'kos-10',
    ownerId: 'owner-1',
    namaKos: 'Kost Surya Lama',
    area: 'Singaraja',
    alamat: 'Jl. Ahmad Yani 5',
    hargaPerBulan: 800000,
    jumlahKamar: 3,
    fasilitas: ['WiFi'],
    tipeKos: 'Campur',
    kontakPemilik: '08123456789',
    deskripsi: 'Deskripsi lama',
  );

  Widget buildFormApp({
    required _FakeFormKosRepository repo,
    Kos? initialKos,
  }) {
    return ChangeNotifierProvider<KosProvider>(
      create: (_) => KosProvider(repository: repo),
      child: MaterialApp(
        home: KosFormScreen(
          ownerId: 'owner-1',
          initialKos: initialKos,
        ),
      ),
    );
  }

  group('T14 KosFormScreen Validasi & Simpan (US04)', () {
    testWidgets(
      'menolak submit saat field kosong, harga <= 0, atau fasilitas belum dipilih',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = _FakeFormKosRepository();
        await tester.pumpWidget(buildFormApp(repo: repo));

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'),
          '0',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'),
          '2',
        );

        await tester.tap(find.text('Simpan Kos'));
        await tester.pumpAndSettle();

        expect(find.text('Nama kos wajib diisi.'), findsOneWidget);
        expect(
          find.text('Harga per bulan harus lebih dari 0.'),
          findsOneWidget,
        );
        expect(
          find.text('Pilih minimal satu fasilitas kos.'),
          findsOneWidget,
        );
        expect(find.text('Tipe kos wajib dipilih.'), findsOneWidget);
        expect(repo.addedItems, isEmpty);
      },
    );

    testWidgets(
      'menyimpan kos baru valid (termasuk jumlah kamar 0, 4 checkbox fasilitas, dan tipe kos)',
      (tester) async {
        final repo = _FakeFormKosRepository();
        await tester.pumpWidget(buildFormApp(repo: repo));

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'),
          'Kost Ganesha Asri',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Area'),
          'Singaraja',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Alamat Lengkap'),
          'Jl. Udayana 12',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'),
          '950000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'),
          '0',
        );

        final scrollable = find.byType(Scrollable).first;
        for (final facility in const [
          'WiFi',
          'AC',
          'Kamar Mandi Dalam',
          'Parkir',
        ]) {
          final item = find.text(facility);
          await tester.scrollUntilVisible(item, 200, scrollable: scrollable);
          await tester.ensureVisible(item);
          await tester.pumpAndSettle();
          await tester.tap(item);
          await tester.pumpAndSettle();
        }

        final tipeDropdown = find.text('Tipe Kos');
        await tester.scrollUntilVisible(
          tipeDropdown,
          200,
          scrollable: scrollable,
        );
        await tester.ensureVisible(tipeDropdown);
        await tester.pumpAndSettle();
        await tester.tap(tipeDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Putri').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Kontak Pemilik'),
          '085238001122',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Deskripsi Kos'),
          'Dekat kampus dan pusat kota',
        );

        final saveButton = find.text('Simpan Kos');
        await tester.scrollUntilVisible(
          saveButton,
          200,
          scrollable: scrollable,
        );
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(repo.addedItems.length, 1);
        expect(repo.addedItems.first.namaKos, 'Kost Ganesha Asri');
        expect(repo.addedItems.first.hargaPerBulan, 950000);
        expect(repo.addedItems.first.jumlahKamar, 0);
        expect(
          repo.addedItems.first.fasilitas,
          ['WiFi', 'AC', 'Kamar Mandi Dalam', 'Parkir'],
        );
        expect(repo.addedItems.first.tipeKos, 'Putri');
      },
    );

    testWidgets(
      'mengubah data kos yang ada dan menampilkan pesan error saat gagal koneksi',
      (tester) async {
        final failRepo = _FakeFormKosRepository(shouldFailNetwork: true);
        await tester.pumpWidget(
          buildFormApp(repo: failRepo, initialKos: existingKos),
        );

        expect(find.text('Ubah Data Kos'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'),
          'Kost Surya Baru',
        );

        final scrollable = find.byType(Scrollable).first;
        final saveButton = find.text('Simpan Perubahan');
        await tester.scrollUntilVisible(
          saveButton,
          200,
          scrollable: scrollable,
        );
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final errorBanner = find.text(
          'Koneksi gagal. Periksa internet Anda dan coba lagi.',
        );
        await tester.scrollUntilVisible(
          errorBanner,
          -200,
          scrollable: scrollable,
        );
        expect(errorBanner, findsOneWidget);
        expect(failRepo.updatedItems, isEmpty);
      },
    );
  });
}
