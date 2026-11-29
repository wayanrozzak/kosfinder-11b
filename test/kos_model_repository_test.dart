import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _sampleKosMap({
  String id = 'kos-1',
  String ownerId = 'owner-1',
  String namaKos = 'Kos Melati',
  String area = 'Singaraja',
  int hargaPerBulan = 900000,
  int jumlahKamar = 3,
}) {
  return {
    'id': id,
    'owner_id': ownerId,
    'nama_kos': namaKos,
    'area': area,
    'alamat': 'Jl. Ahmad Yani No. 10, Singaraja',
    'harga_per_bulan': hargaPerBulan,
    'jumlah_kamar': jumlahKamar,
    'fasilitas': ['WiFi', 'AC', 'Parkir'],
    'tipe_kos': 'Campur',
    'kontak_pemilik': '081234567890',
    'deskripsi': 'Dekat kampus, lingkungan tenang dan bersih.',
    'created_at': '2026-11-01T10:00:00.000Z',
    'updated_at': '2026-11-02T12:00:00.000Z',
  };
}

class FakeSupabaseClient extends Fake implements SupabaseClient {
  FakeSupabaseClient({
    List<Map<String, dynamic>>? rows,
    this._errorToThrow,
  }) : _rows = rows ?? const [];

  final List<Map<String, dynamic>> _rows;
  final Object? _errorToThrow;
  String? lastTable;
  String? lastOrderColumn;
  bool? lastOrderAscending;

  @override
  SupabaseQueryBuilder from(String table) {
    lastTable = table;
    return FakeSupabaseQueryBuilder(
      rows: _rows,
      errorToThrow: _errorToThrow,
      onOrder: (column, ascending) {
        lastOrderColumn = column;
        lastOrderAscending = ascending;
      },
    );
  }
}

class FakeSupabaseQueryBuilder extends Fake implements SupabaseQueryBuilder {
  FakeSupabaseQueryBuilder({
    required this._rows,
    this._errorToThrow,
    this._onOrder,
  });

  final List<Map<String, dynamic>> _rows;
  final Object? _errorToThrow;
  final void Function(String column, bool ascending)? _onOrder;

  @override
  PostgrestFilterBuilder<PostgrestList> select([String columns = '*']) {
    return FakePostgrestFilterBuilder(
      rows: _rows,
      errorToThrow: _errorToThrow,
      onOrder: _onOrder,
    );
  }
}

class FakePostgrestFilterBuilder extends Fake
    implements PostgrestFilterBuilder<PostgrestList> {
  FakePostgrestFilterBuilder({
    required this._rows,
    this._errorToThrow,
    this._onOrder,
  });

  final List<Map<String, dynamic>> _rows;
  final Object? _errorToThrow;
  final void Function(String column, bool ascending)? _onOrder;

  @override
  PostgrestTransformBuilder<PostgrestList> order(
    String column, {
    bool ascending = false,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    _onOrder?.call(column, ascending);
    return FakePostgrestTransformBuilder<PostgrestList>(() async {
      if (_errorToThrow != null) {
        throw _errorToThrow;
      }
      return _rows;
    });
  }

  @override
  PostgrestFilterBuilder<PostgrestList> eq(String column, Object value) {
    final filtered = _rows.where((row) => row[column] == value).toList();
    return FakePostgrestFilterBuilder(
      rows: filtered,
      errorToThrow: _errorToThrow,
      onOrder: _onOrder,
    );
  }

  @override
  PostgrestTransformBuilder<PostgrestMap?> maybeSingle() {
    return FakePostgrestTransformBuilder<PostgrestMap?>(() async {
      if (_errorToThrow != null) {
        throw _errorToThrow;
      }
      if (_rows.isEmpty) {
        return null;
      }
      return _rows.first;
    });
  }
}

class FakePostgrestTransformBuilder<T> extends Fake
    implements PostgrestTransformBuilder<T> {
  FakePostgrestTransformBuilder(this._execute);

  final Future<T> Function() _execute;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) {
    return _execute().then(onValue, onError: onError);
  }

  @override
  Future<T> catchError(
    Function onError, {
    bool Function(Object error)? test,
  }) {
    return _execute().catchError(onError, test: test);
  }

  @override
  Future<T> whenComplete(FutureOr<void> Function() action) {
    return _execute().whenComplete(action);
  }

  @override
  Future<T> timeout(
    Duration timeLimit, {
    FutureOr<T> Function()? onTimeout,
  }) {
    return _execute().timeout(timeLimit, onTimeout: onTimeout);
  }

  @override
  Stream<T> asStream() => _execute().asStream();
}

void main() {
  group('Model Kos', () {
    test('Kos.fromMap memetakan seluruh kolom dan 9 atribut wajib dengan benar',
        () {
      final kos = Kos.fromMap(_sampleKosMap());

      expect(kos.id, 'kos-1');
      expect(kos.ownerId, 'owner-1');
      expect(kos.namaKos, 'Kos Melati');
      expect(kos.area, 'Singaraja');
      expect(kos.alamat, 'Jl. Ahmad Yani No. 10, Singaraja');
      expect(kos.hargaPerBulan, 900000);
      expect(kos.jumlahKamar, 3);
      expect(kos.fasilitas, ['WiFi', 'AC', 'Parkir']);
      expect(kos.tipeKos, 'Campur');
      expect(kos.kontakPemilik, '081234567890');
      expect(kos.deskripsi, 'Dekat kampus, lingkungan tenang dan bersih.');
      expect(kos.createdAt, DateTime.parse('2026-11-01T10:00:00.000Z'));
      expect(kos.updatedAt, DateTime.parse('2026-11-02T12:00:00.000Z'));
      expect(kos.isPenuh, isFalse);
    });

    test('isPenuh bernilai true ketika jumlah_kamar bernilai 0', () {
      final kos = Kos.fromMap(_sampleKosMap(jumlahKamar: 0));

      expect(kos.jumlahKamar, 0);
      expect(kos.isPenuh, isTrue);
    });

    test('Kos.fromMap melempar FormatException jika tipe data field wajib salah',
        () {
      final invalidMap = _sampleKosMap()..['harga_per_bulan'] = 'bukan-angka';

      expect(
        () => Kos.fromMap(invalidMap),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('KosRepository', () {
    test('fetchKosList mengembalikan daftar Kos dari data dummy Supabase',
        () async {
      final fakeClient = FakeSupabaseClient(
        rows: [
          _sampleKosMap(id: 'kos-1', namaKos: 'Kos Melati'),
          _sampleKosMap(id: 'kos-2', namaKos: 'Kos Mawar', jumlahKamar: 0),
        ],
      );
      final repository = KosRepository(client: fakeClient);

      final result = await repository.fetchKosList();

      expect(fakeClient.lastTable, 'kos');
      expect(fakeClient.lastOrderColumn, 'created_at');
      expect(fakeClient.lastOrderAscending, isFalse);
      expect(result, hasLength(2));
      expect(result[0].namaKos, 'Kos Melati');
      expect(result[1].namaKos, 'Kos Mawar');
      expect(result[1].isPenuh, isTrue);
    });

    test('fetchKosList mengembalikan list kosong saat database kos kosong',
        () async {
      final fakeClient = FakeSupabaseClient(rows: const []);
      final repository = KosRepository(client: fakeClient);

      final result = await repository.fetchKosList();

      expect(result, isEmpty);
    });

    test('fetchKosById mengembalikan Kos yang cocok atau null jika tidak ada',
        () async {
      final fakeClient = FakeSupabaseClient(
        rows: [
          _sampleKosMap(id: 'kos-1', namaKos: 'Kos Melati'),
          _sampleKosMap(id: 'kos-2', namaKos: 'Kos Mawar'),
        ],
      );
      final repository = KosRepository(client: fakeClient);

      final found = await repository.fetchKosById('kos-2');
      final notFound = await repository.fetchKosById('kos-999');

      expect(found, isNotNull);
      expect(found!.id, 'kos-2');
      expect(found.namaKos, 'Kos Mawar');
      expect(notFound, isNull);
    });

    test(
        'fetchKosList dan fetchKosById memetakan SocketException menjadi error jaringan',
        () async {
      final fakeClient = FakeSupabaseClient(
        errorToThrow: const SocketException('No route to host'),
      );
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.network)
              .having(
                (e) => e.message,
                'message',
                'Koneksi gagal. Periksa internet Anda dan coba lagi.',
              ),
        ),
      );

      await expectLater(
        repository.fetchKosById('kos-1'),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.network)
              .having(
                (e) => e.message,
                'message',
                'Koneksi gagal. Periksa internet Anda dan coba lagi.',
              ),
        ),
      );
    });

    test('TimeoutException dipetakan sebagai error jaringan', () async {
      final fakeClient = FakeSupabaseClient(
        errorToThrow: TimeoutException('Request timeout'),
      );
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.network)
              .having(
                (e) => e.message,
                'message',
                'Koneksi gagal. Periksa internet Anda dan coba lagi.',
              ),
        ),
      );
    });

    test('HttpException dipetakan sebagai error jaringan', () async {
      final fakeClient = FakeSupabaseClient(
        errorToThrow: const HttpException('Connection closed before full header'),
      );
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.network)
              .having(
                (e) => e.message,
                'message',
                'Koneksi gagal. Periksa internet Anda dan coba lagi.',
              ),
        ),
      );
    });

    test('HandshakeException dipetakan sebagai error jaringan', () async {
      final fakeClient = FakeSupabaseClient(
        errorToThrow: const HandshakeException('TLS handshake failed'),
      );
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosById('kos-1'),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.network)
              .having(
                (e) => e.message,
                'message',
                'Koneksi gagal. Periksa internet Anda dan coba lagi.',
              ),
        ),
      );
    });

    test(
        'PostgrestException dipetakan sebagai error server, bukan pesan koneksi gagal',
        () async {
      final fakeClient = FakeSupabaseClient(
        errorToThrow: const PostgrestException(
          message: 'relation "public.kos" does not exist',
          code: '42P01',
        ),
      );
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.server)
              .having(
                (e) => e.message,
                'message',
                isNot('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
              ),
        ),
      );
    });

    test('Data tidak sesuai format dipetakan sebagai error dataFormat',
        () async {
      final corruptRow = _sampleKosMap()..remove('nama_kos');
      final fakeClient = FakeSupabaseClient(rows: [corruptRow]);
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.dataFormat)
              .having(
                (e) => e.message,
                'message',
                isNot('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
              ),
        ),
      );
    });

    test('Exception tak terduga dipetakan sebagai error unknown, bukan jaringan',
        () async {
      final fakeClient = FakeSupabaseClient(
        errorToThrow: StateError('Unexpected internal state'),
      );
      final repository = KosRepository(client: fakeClient);

      await expectLater(
        repository.fetchKosById('kos-1'),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.type, 'type', KosErrorType.unknown)
              .having(
                (e) => e.message,
                'message',
                isNot('Koneksi gagal. Periksa internet Anda dan coba lagi.'),
              ),
        ),
      );
    });
  });
}
