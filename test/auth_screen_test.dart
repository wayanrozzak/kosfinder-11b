import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

class _FakeKosRepository extends KosRepository {
  @override
  Future<List<Kos>> fetchKosList() async {
    return const [
      Kos(
        id: '1',
        ownerId: 'owner-1',
        namaKos: 'Kost Melati Indah',
        area: 'Singaraja',
        alamat: 'Jl. Melati No. 10',
        hargaPerBulan: 750000,
        jumlahKamar: 4,
        fasilitas: ['WiFi'],
        tipeKos: 'Campur',
        kontakPemilik: '081234567890',
        deskripsi: 'Nyaman dekat kampus',
      ),
    ];
  }

  @override
  Future<List<Kos>> fetchOwnerKos(String ownerId) async {
    return const [];
  }
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    this.shouldFailLogin = false,
    this.shouldFailNetwork = false,
  });

  final bool shouldFailLogin;
  final bool shouldFailNetwork;

  String? _userId;
  String? _email;

  @override
  String? get currentUserId => _userId;

  @override
  String? get currentUserEmail => _email;

  @override
  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Email dan kata sandi wajib diisi.',
      );
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Format email tidak valid.',
      );
    }
    if (shouldFailNetwork) {
      throw const AuthRepositoryException(
        type: AuthErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }
    _userId = 'owner-1';
    _email = trimmed;
    return _userId;
  }

  @override
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Email dan kata sandi wajib diisi.',
      );
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidInput,
        message: 'Format email tidak valid.',
      );
    }
    if (shouldFailNetwork) {
      throw const AuthRepositoryException(
        type: AuthErrorType.network,
        message: 'Koneksi gagal. Periksa internet Anda dan coba lagi.',
      );
    }
    if (shouldFailLogin) {
      throw const AuthRepositoryException(
        type: AuthErrorType.invalidCredentials,
        message: 'Email atau kata sandi tidak sesuai.',
      );
    }
    _userId = 'owner-1';
    _email = trimmed;
    return _userId;
  }

  @override
  Future<void> logout() async {
    _userId = null;
    _email = null;
  }
}

Widget _buildApp({
  required AuthProvider authProvider,
  required KosProvider kosProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
    ],
    child: const MaterialApp(
      home: KosListScreen(),
    ),
  );
}

void main() {
  group('T08 AuthScreen & Akses Menu Pemilik (US03)', () {
    testWidgets(
      'US03-AC1 & AC3: daftar publik tetap terbuka tanpa login, bisa login dan logout',
      (tester) async {
        final authProvider = AuthProvider(repository: _FakeAuthRepository());
        final kosProvider = KosProvider(repository: _FakeKosRepository());

        await tester.pumpWidget(
          _buildApp(authProvider: authProvider, kosProvider: kosProvider),
        );
        await tester.pumpAndSettle();

        // Daftar kos publik tampil tanpa login.
        expect(find.text('Kost Melati Indah'), findsOneWidget);

        // Buka menu pemilik dari AppBar.
        await tester.tap(find.byTooltip('Menu Pemilik'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk Pemilik Kos'), findsOneWidget);

        // Login valid.
        await tester.enterText(
          find.widgetWithText(TextField, 'Email'),
          'pemilik@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Kata Sandi'),
          'password123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(authProvider.isAuthenticated, isTrue);

        // Buka kembali menu pemilik (OwnerKosListScreen) lalu logout.
        await tester.tap(find.byTooltip('Akun Pemilik'));
        await tester.pumpAndSettle();
        expect(find.text('Kelola Kos Pemilik'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.logout));
        await tester.pumpAndSettle();
        expect(authProvider.isAuthenticated, isFalse);
        expect(find.text('Masuk Pemilik Kos'), findsOneWidget);
      },
    );

    testWidgets(
      'US03-AC2: menampilkan error kredensial keliru di AuthScreen',
      (tester) async {
        final failLoginProvider = AuthProvider(
          repository: _FakeAuthRepository(shouldFailLogin: true),
        );
        final kosProvider = KosProvider(repository: _FakeKosRepository());

        await tester.pumpWidget(
          _buildApp(authProvider: failLoginProvider, kosProvider: kosProvider),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Menu Pemilik'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Email'),
          'salah@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Kata Sandi'),
          'salah123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(find.text('Email atau kata sandi tidak sesuai.'), findsOneWidget);
      },
    );

    testWidgets(
      'US03-AC2: menampilkan error gagal jaringan di AuthScreen',
      (tester) async {
        final offlineProvider = AuthProvider(
          repository: _FakeAuthRepository(shouldFailNetwork: true),
        );
        final kosProvider = KosProvider(repository: _FakeKosRepository());

        await tester.pumpWidget(
          _buildApp(authProvider: offlineProvider, kosProvider: kosProvider),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Menu Pemilik'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Email'),
          'pemilik@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Kata Sandi'),
          'password123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(
          find.text('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
          findsOneWidget,
        );
      },
    );
  });
}