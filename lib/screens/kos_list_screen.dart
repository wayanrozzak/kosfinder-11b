import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'kos_detail_screen.dart';
import 'owner_kos_list_screen.dart';

/// Halaman utama daftar kos publik yang dapat diakses tanpa login.
class KosListScreen extends StatefulWidget {
  const KosListScreen({super.key});

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minHargaController = TextEditingController();
  final TextEditingController _maxHargaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<KosProvider>().loadKosList();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minHargaController.dispose();
    _maxHargaController.dispose();
    super.dispose();
  }

  void _openAbout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AboutScreen(),
      ),
    );
  }

  void _openOwnerMenu() {
    final isAuthenticated = _isOwnerAuthenticated(context, listen: false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => isAuthenticated
            ? const OwnerKosListScreen()
            : const AuthScreen(),
      ),
    );
  }

  void _openDetail(Kos kos) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KosDetailScreen(kosId: kos.id),
      ),
    );
  }

  void _applyPriceInputs(KosProvider provider) {
    final minText = _minHargaController.text.trim();
    final maxText = _maxHargaController.text.trim();

    final minVal = minText.isEmpty ? null : int.tryParse(minText);
    final maxVal = maxText.isEmpty ? null : int.tryParse(maxText);

    provider.setPriceFilter(minHarga: minVal, maxHarga: maxVal);
  }

  void _resetAllFilters(KosProvider provider) {
    _searchController.clear();
    _minHargaController.clear();
    _maxHargaController.clear();
    provider.resetFilters();
  }

  bool _isOwnerAuthenticated(BuildContext context, {bool listen = true}) {
    try {
      final authProvider = listen
          ? context.watch<AuthProvider>()
          : context.read<AuthProvider>();
      return authProvider.isAuthenticated;
    } on ProviderNotFoundException {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = _isOwnerAuthenticated(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          IconButton(
            tooltip: isAuthenticated ? 'Akun Pemilik' : 'Menu Pemilik',
            icon: Icon(
              isAuthenticated ? Icons.manage_accounts : Icons.person_outline,
            ),
            onPressed: _openOwnerMenu,
          ),
          IconButton(
            tooltip: 'Tentang Aplikasi',
            icon: const Icon(Icons.info_outline),
            onPressed: _openAbout,
          ),
        ],
      ),
      body: Consumer<KosProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (provider.errorMessage != null) {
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
                      provider.errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: provider.loadKosList,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: provider.loadKosList,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: provider.setSearchQuery,
                  decoration: InputDecoration(
                    labelText: 'Cari nama kos atau area',
                    hintText: 'Contoh: Singaraja atau Melati',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              provider.setSearchQuery('');
                            },
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Filter Harga & Fasilitas',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            TextButton(
                              onPressed: () => _resetAllFilters(provider),
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _minHargaController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                onChanged: (_) => _applyPriceInputs(provider),
                                decoration: const InputDecoration(
                                  labelText: 'Harga Min (Rp)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _maxHargaController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                onChanged: (_) => _applyPriceInputs(provider),
                                decoration: const InputDecoration(
                                  labelText: 'Harga Maks (Rp)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (provider.filterValidationError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            provider.filterValidationError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: KosProvider.availableFacilities.map((
                            facility,
                          ) {
                            final selected = provider.selectedFacilities
                                .contains(facility);
                            return FilterChip(
                              label: Text(facility),
                              selected: selected,
                              onSelected: (_) =>
                                  provider.toggleFacility(facility),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (provider.hasFilterValidationError)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Perbaiki rentang harga untuk melihat daftar kos.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else if (provider.kosList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        provider.hasSourceData
                            ? 'Kos tidak ditemukan'
                            : 'Belum ada data kos tersedia',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...List.generate(provider.kosList.length, (index) {
                    final kos = provider.kosList[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == provider.kosList.length - 1 ? 0 : 12,
                      ),
                      child: _KosCard(
                        kos: kos,
                        onTap: () => _openDetail(kos),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  const _KosCard({
    required this.kos,
    required this.onTap,
  });

  final Kos kos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kos.namaKos,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      kos.area,
                      style: textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _formatHargaPerBulan(kos.hargaPerBulan),
                style: textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatHargaPerBulan(int harga) {
    final digits = harga.toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final positionFromEnd = digits.length - i;
      if (i > 0 && positionFromEnd % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return 'Rp$buffer / bulan';
  }
}