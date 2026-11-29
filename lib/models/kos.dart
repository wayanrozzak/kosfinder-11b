/// Model data kos yang memetakan baris tabel `public.kos` di Supabase.
class Kos {
  const Kos({
    required this.id,
    required this.ownerId,
    required this.namaKos,
    required this.area,
    required this.alamat,
    required this.hargaPerBulan,
    required this.jumlahKamar,
    required this.fasilitas,
    required this.tipeKos,
    required this.kontakPemilik,
    required this.deskripsi,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String namaKos;
  final String area;
  final String alamat;
  final int hargaPerBulan;
  final int jumlahKamar;
  final List<String> fasilitas;
  final String tipeKos;
  final String kontakPemilik;
  final String deskripsi;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Mengembalikan `true` bila tidak ada kamar tersedia (`jumlahKamar == 0`).
  bool get isPenuh => jumlahKamar == 0;

  /// Mengonversi map baris hasil query Supabase ke model [Kos].
  factory Kos.fromMap(Map<String, dynamic> map) {
    return Kos(
      id: _requireString(map, 'id'),
      ownerId: _requireString(map, 'owner_id'),
      namaKos: _requireString(map, 'nama_kos'),
      area: _requireString(map, 'area'),
      alamat: _requireString(map, 'alamat'),
      hargaPerBulan: _requireInt(map, 'harga_per_bulan'),
      jumlahKamar: _requireInt(map, 'jumlah_kamar'),
      fasilitas: _parseFasilitas(map['fasilitas']),
      tipeKos: _requireString(map, 'tipe_kos'),
      kontakPemilik: _requireString(map, 'kontak_pemilik'),
      deskripsi: _requireString(map, 'deskripsi'),
      createdAt: _parseOptionalDateTime(map['created_at']),
      updatedAt: _parseOptionalDateTime(map['updated_at']),
    );
  }

  static String _requireString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String) {
      throw FormatException('Field $key harus berupa teks.');
    }
    return value;
  }

  static int _requireInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    throw FormatException('Field $key harus berupa angka.');
  }

  static List<String> _parseFasilitas(Object? value) {
    if (value == null) {
      return const [];
    }
    if (value is! List) {
      throw const FormatException('Field fasilitas harus berupa daftar.');
    }
    return List<String>.unmodifiable(
      value.map((item) {
        if (item is! String) {
          throw const FormatException('Item fasilitas harus berupa teks.');
        }
        return item;
      }),
    );
  }

  static DateTime? _parseOptionalDateTime(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.parse(value);
    }
    throw const FormatException('Format tanggal tidak valid.');
  }
}
