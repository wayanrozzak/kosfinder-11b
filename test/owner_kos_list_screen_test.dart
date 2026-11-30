import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/owner_kos_list_screen.dart';
import 'package:provider/provider.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.userId = 'owner-a', this.email = 'a@kos.id'});

  final String userId;
  final String email;
  bool loggedOut = false;

  @override
  String? get currentUserId => loggedOut ? null : userId;

  @override
  String? get currentUserEmail => loggedOut ? null : email;

  @override
  Future<void> logout() async {
    loggedOut = true;
  }
}

class _FakeOwnerRepository extends KosRepository {
  _FakeOwnerRepository({
    this.items = const [],
    this.shouldDenyDelete = false,
  });

  final List<Kos> items;
  final bool shouldDenyDelete;
  final List<String> deletedIds = <String>[];

  @override
  Future<List<Kos>> fetchOwnerKos(String ownerId) async {
    return items.where((kos) => kos.ownerId == ownerId).toList();
  }

  @override
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  }) async {
    if (shouldDenyDelete) {
      throw const KosRepositoryException(
        type: KosErrorType.permissionDenied,
        message: KosRepository.permissionDeniedMessage,
      );
    }
    deletedIds.add(kosId);
  }
}

void main() {
  const sampleKos = <Kos>[
    Kos(
      id: 'k-a1',
      ownerId: 'owner-a',
      namaKos: 'Kost Melati Pemilik A',
      area: 'Singaraja',
      alamat: 'Jl. Melati 1',
      hargaPerBulan: 750000,
      jumlahKamar: 4,
      fasilitas: ['WiFi'],
      tipeKos: 'Campur',
      kontakPemilik: '0811111111',
      deskripsi: 'Kos milik A',
    ),
    Kos(
      id: 'k-b1',
      ownerId: 'owner-b',
      namaKos: 'Kost Mawar Pemilik B',
      area: 'Denpasar',
      alamat: 'Jl. Mawar 2',
      hargaPerBulan: 1200000,
      jumlahKamar: 2,
      fasilitas: ['AC'],
      tipeKos: 'Putri',
      kontakPemilik: '0822222222',
      deskripsi: 'Kos milik B',
    ),
  ];

  Widget buildTestApp({
    required _FakeAuthRepository authRepo,
    required _FakeOwnerRepository kosRepo,
  }) {
    final authProvider = AuthProvider(repository: authRepo)..syncCurrentSession();
    final kosProvider = KosProvider(repository: kosRepo);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
      ],
      child: const MaterialApp(
        home: OwnerKosListScreen(),
      ),
    );
  }

  group('T13 OwnerKosListScreen & Isolasi Pemilik', () {
    testWidgets(
      'menampilkan kos milik pemilik aktif saja dan menyembunyikan milik pemilik lain',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            authRepo: _FakeAuthRepository(userId: 'owner-a', email: 'a@kos.id'),
            kosRepo: _FakeOwnerRepository(items: sampleKos),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kost Melati Pemilik A'), findsOneWidget);
        expect(find.text('Kost Mawar Pemilik B'), findsNothing);
      },
    );

    testWidgets(
      'membuka dialog konfirmasi hapus dan membatalkan jika tekan Batal',
      (tester) async {
        final kosRepo = _FakeOwnerRepository(items: sampleKos);
        await tester.pumpWidget(
          buildTestApp(
            authRepo: _FakeAuthRepository(userId: 'owner-a', email: 'a@kos.id'),
            kosRepo: kosRepo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hapus').first);
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Hapus Kos'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        expect(kosRepo.deletedIds, isEmpty);
        expect(find.text('Kost Melati Pemilik A'), findsOneWidget);
      },
    );

    testWidgets(
      'menghapus kos milik sendiri saat konfirmasi Hapus ditekan',
      (tester) async {
        final kosRepo = _FakeOwnerRepository(items: sampleKos);
        await tester.pumpWidget(
          buildTestApp(
            authRepo: _FakeAuthRepository(userId: 'owner-a', email: 'a@kos.id'),
            kosRepo: kosRepo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hapus').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(kosRepo.deletedIds, equals(['k-a1']));
        expect(find.text('Kost Melati Pemilik A'), findsNothing);
      },
    );

    testWidgets(
      'menampilkan pesan izin RLS saat penghapusan ditolak',
      (tester) async {
        final kosRepo = _FakeOwnerRepository(
          items: sampleKos,
          shouldDenyDelete: true,
        );
        await tester.pumpWidget(
          buildTestApp(
            authRepo: _FakeAuthRepository(userId: 'owner-a', email: 'a@kos.id'),
            kosRepo: kosRepo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hapus').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(
          find.text('Anda tidak memiliki izin untuk melakukan tindakan ini'),
          findsWidgets,
        );
        expect(find.text('Kost Melati Pemilik A'), findsOneWidget);
      },
    );

    testWidgets(
      'melakukan logout dan kembali ke halaman masuk pemilik',
      (tester) async {
        final authRepo = _FakeAuthRepository(userId: 'owner-a', email: 'a@kos.id');
        await tester.pumpWidget(
          buildTestApp(
            authRepo: authRepo,
            kosRepo: _FakeOwnerRepository(items: sampleKos),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.logout));
        await tester.pumpAndSettle();

        expect(authRepo.loggedOut, isTrue);
        expect(find.text('Masuk Pemilik Kos'), findsOneWidget);
      },
    );
  });
}