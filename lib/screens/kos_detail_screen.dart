
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/kos_provider.dart';

/// Halaman yang menampilkan seluruh informasi detail sebuah kos.
class KosDetailScreen extends StatefulWidget {
  const KosDetailScreen({
    super.key,
    required this.kosId,
  });

  final String kosId;

  @override
  State<KosDetailScreen> createState() => _KosDetailScreenState();
}

class _KosDetailScreenState extends State<KosDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<KosProvider>().loadKosDetail(widget.kosId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kos'),
      ),
      body: Consumer<KosProvider>(
        builder: (context, provider, _) {
          if (provider.isLoadingDetail) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (provider.detailErrorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.wifi_off_outlined,
                      size: 56,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      provider.detailErrorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        provider.loadKosDetail(widget.kosId);
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final kos = provider.kosDetail;
          if (kos == null) {
            return const Center(
              child: Text('Data kos tidak ditemukan.'),
            );
          }

          return _buildDetailContent(context, kos);
        },
      ),
    );
  }

  Widget _buildDetailContent(BuildContext context, Kos kos) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          kos.namaKos,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.location_on_outlined, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(kos.area)),
          ],
        ),
        const SizedBox(height: 24),
        _DetailItem(
          icon: Icons.home_outlined,
          label: 'Alamat Lengkap',
          value: kos.alamat,
        ),
        _DetailItem(
          icon: Icons.payments_outlined,
          label: 'Harga per Bulan',
          value: _formatHarga(kos.hargaPerBulan),
        ),
        _DetailItem(
          icon: Icons.bed_outlined,
          label: 'Ketersediaan Kamar',
          value: kos.isPenuh
              ? 'Penuh'
              : '${kos.jumlahKamar} kamar tersedia',
        ),
        _DetailItem(
          icon: Icons.wifi_outlined,
          label: 'Fasilitas',
          value: kos.fasilitas.isEmpty
              ? 'Belum ada informasi fasilitas'
              : kos.fasilitas.join(', '),
        ),
        _DetailItem(
          icon: Icons.people_outline,
          label: 'Tipe Kos',
          value: kos.tipeKos,
        ),
        _DetailItem(
          icon: Icons.phone_outlined,
          label: 'Kontak Pemilik',
          value: kos.kontakPemilik,
        ),
        _DetailItem(
          icon: Icons.description_outlined,
          label: 'Deskripsi',
          value: kos.deskripsi,
        ),
      ],
    );
  }

  String _formatHarga(int harga) {
    final digits = harga.toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return 'Rp$buffer / bulan';
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
 