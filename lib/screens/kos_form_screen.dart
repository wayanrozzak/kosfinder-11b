import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/kos_provider.dart';

/// Halaman formulir untuk menambah atau mengubah data kos milik pemilik.
class KosFormScreen extends StatefulWidget {
  const KosFormScreen({
    super.key,
    required this.ownerId,
    this.initialKos,
  });

  final String ownerId;
  final Kos? initialKos;

  bool get isEditing => initialKos != null;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  static const List<String> _tipeKosOptions = <String>[
    'Campur',
    'Putra',
    'Putri',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _namaKosController;
  late final TextEditingController _areaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _hargaController;
  late final TextEditingController _jumlahKamarController;
  late final TextEditingController _kontakController;
  late final TextEditingController _deskripsiController;

  late Set<String> _selectedFacilities;
  late String? _selectedTipeKos;
  String? _facilityErrorText;

  @override
  void initState() {
    super.initState();
    final kos = widget.initialKos;

    _namaKosController = TextEditingController(text: kos?.namaKos ?? '');
    _areaController = TextEditingController(text: kos?.area ?? '');
    _alamatController = TextEditingController(text: kos?.alamat ?? '');
    _hargaController = TextEditingController(
      text: kos != null ? kos.hargaPerBulan.toString() : '',
    );
    _jumlahKamarController = TextEditingController(
      text: kos != null ? kos.jumlahKamar.toString() : '',
    );
    _kontakController = TextEditingController(text: kos?.kontakPemilik ?? '');
    _deskripsiController = TextEditingController(text: kos?.deskripsi ?? '');

    final allowedFacilities = KosProvider.availableFacilities.toSet();
    _selectedFacilities = kos != null
        ? kos.fasilitas.where(allowedFacilities.contains).toSet()
        : <String>{};

    _selectedTipeKos =
        (kos != null && _tipeKosOptions.contains(kos.tipeKos))
            ? kos.tipeKos
            : null;
  }

  @override
  void dispose() {
    _namaKosController.dispose();
    _areaController.dispose();
    _alamatController.dispose();
    _hargaController.dispose();
    _jumlahKamarController.dispose();
    _kontakController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  String? _validateRequiredText(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  String? _validateHarga(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Harga per bulan wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return 'Harga per bulan harus lebih dari 0.';
    }
    return null;
  }

  String? _validateJumlahKamar(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah kamar wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Jumlah kamar harus berupa angka bulat 0 atau lebih.';
    }
    return null;
  }

  String? _validateTipeKos(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Tipe kos wajib dipilih.';
    }
    return null;
  }

  void _toggleFacility(String facility, bool checked) {
    setState(() {
      if (checked) {
        _selectedFacilities.add(facility);
      } else {
        _selectedFacilities.remove(facility);
      }
      if (_selectedFacilities.isNotEmpty) {
        _facilityErrorText = null;
      }
    });
  }

  Future<void> _handleSave() async {
    final provider = context.read<KosProvider>();
    provider.clearSubmitError();

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final hasFacility = _selectedFacilities.isNotEmpty;

    setState(() {
      _facilityErrorText =
          hasFacility ? null : 'Pilih minimal satu fasilitas kos.';
    });

    if (!isFormValid || !hasFacility) {
      return;
    }

    final harga = int.parse(_hargaController.text.trim());
    final jumlahKamar = int.parse(_jumlahKamarController.text.trim());
    final orderedFacilities = KosProvider.availableFacilities
        .where(_selectedFacilities.contains)
        .toList(growable: false);

    final existing = widget.initialKos;
    final payload = Kos(
      id: existing?.id ?? '',
      ownerId: existing?.ownerId.isNotEmpty == true
          ? existing!.ownerId
          : widget.ownerId.trim(),
      namaKos: _namaKosController.text.trim(),
      area: _areaController.text.trim(),
      alamat: _alamatController.text.trim(),
      hargaPerBulan: harga,
      jumlahKamar: jumlahKamar,
      fasilitas: orderedFacilities,
      tipeKos: _selectedTipeKos!.trim(),
      kontakPemilik: _kontakController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      createdAt: existing?.createdAt,
      updatedAt: existing?.updatedAt,
    );

    final success = widget.isEditing
        ? await provider.updateKos(payload)
        : await provider.addKos(payload);

    if (!mounted || !success) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEditing
              ? 'Data kos "${payload.namaKos}" berhasil diperbarui.'
              : 'Data kos "${payload.namaKos}" berhasil ditambahkan.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.watch<KosProvider>().isSubmittingKos;
    final submitError = context.watch<KosProvider>().submitErrorMessage;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Ubah Data Kos' : 'Tambah Data Kos'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (submitError != null) ...[
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    submitError,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _namaKosController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama Kos',
                border: OutlineInputBorder(),
              ),
              validator: (value) => _validateRequiredText(value, 'Nama kos'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _areaController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Area',
                border: OutlineInputBorder(),
              ),
              validator: (value) => _validateRequiredText(value, 'Area'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _alamatController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Alamat Lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _validateRequiredText(value, 'Alamat lengkap'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _hargaController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Harga per Bulan (Rp)',
                border: OutlineInputBorder(),
              ),
              validator: _validateHarga,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _jumlahKamarController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Jumlah Kamar Tersedia',
                border: OutlineInputBorder(),
              ),
              validator: _validateJumlahKamar,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fasilitas Kos',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    ...KosProvider.availableFacilities.map((facility) {
                      final checked = _selectedFacilities.contains(facility);
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(facility),
                        value: checked,
                        onChanged: isSubmitting
                            ? null
                            : (val) => _toggleFacility(facility, val ?? false),
                      );
                    }),
                    if (_facilityErrorText != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _facilityErrorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedTipeKos,
              decoration: const InputDecoration(
                labelText: 'Tipe Kos',
                border: OutlineInputBorder(),
              ),
              items: _tipeKosOptions
                  .map(
                    (tipe) => DropdownMenuItem<String>(
                      value: tipe,
                      child: Text(tipe),
                    ),
                  )
                  .toList(),
              onChanged: isSubmitting
                  ? null
                  : (value) {
                      setState(() {
                        _selectedTipeKos = value;
                      });
                    },
              validator: _validateTipeKos,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _kontakController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Kontak Pemilik',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _validateRequiredText(value, 'Kontak pemilik'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deskripsiController,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Kos',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _validateRequiredText(value, 'Deskripsi kos'),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: isSubmitting ? null : _handleSave,
              icon: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                widget.isEditing ? 'Simpan Perubahan' : 'Simpan Kos',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
