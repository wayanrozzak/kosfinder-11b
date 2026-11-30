import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import 'auth_screen.dart';
import 'kos_form_screen.dart';

/// Halaman pengelolaan daftar kos milik pemilik yang sedang login.
class OwnerKosListScreen extends StatefulWidget {
  const OwnerKosListScreen({
    super.key,
    this.onAddKos,
    this.onEditKos,
  });

  final Future<void> Function(BuildContext context, String ownerId)? onAddKos;
  final Future<void> Function(BuildContext context, Kos kos)? onEditKos;

  @override
  State<OwnerKosListScreen> createState() => _OwnerKosListScreenState();
}

class _OwnerKosListScreenState extends State<OwnerKosListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _refreshOwnerKos();
    });
  }

  String? _currentUserId() {
    try {
      return context.read<AuthProvider>().userId;
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _refreshOwnerKos() async {
    final ownerId = _currentUserId();
    await context.read<KosProvider>().loadOwnerKos(ownerId);
  }

  Future<void> _handleAddPressed() async {
    final ownerId = _currentUserId();
    if (ownerId == null || ownerId.isEmpty) {
      return;
    }

    if (widget.onAddKos != null) {
      await widget.onAddKos!(context, ownerId);
      if (!mounted) {
        return;
      }
      await _refreshOwnerKos();
      return;
    }

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(ownerId: ownerId),
      ),
    );
    if (!mounted) {
      return;
    }
    await _refreshOwnerKos();
  }

  Future<void> _handleEditPressed(Kos kos) async {
    final ownerId = _currentUserId() ?? kos.ownerId;
    if (widget.onEditKos != null) {
      await widget.onEditKos!(context, kos);
      if (!mounted) {
        return;
      }
      await _refreshOwnerKos();
      return;
    }

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(
          ownerId: ownerId,
          initialKos: kos,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _refreshOwnerKos();
  }

  Future<void> _handleDeletePressed(Kos kos) async {
    final kosProvider = context.read<KosProvider>();
    final ownerId = _currentUserId() ?? kos.ownerId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Hapus Kos'),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${kos.namaKos}"? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final success = await kosProvider.deleteKos(
      kosId: kos.id,
      ownerId: ownerId,
    );

    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    if (success) {
      messenger.showSnackBar(
        SnackBar(content: Text('"${kos.namaKos}" berhasil dihapus.')),
      );
    } else if (kosProvider.submitErrorMessage != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(kosProvider.submitErrorMessage!)),
      );
    }
  }

  Future<void> _handleLogout() async {
    final kosProvider = context.read<KosProvider>();
    AuthProvider? authProvider;
    try {
      authProvider = context.read<AuthProvider>();
    } on ProviderNotFoundException {
      authProvider = null;
    }

    kosProvider.clearOwnerKos();

    if (authProvider != null) {
      final success = await authProvider.logout();
      if (!mounted || !success) {
        return;
      }
    }

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Anda telah keluar dari akun pemilik.')),
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const AuthScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AuthProvider? authProvider;
    try {
      authProvider = context.watch<AuthProvider>();
    } on ProviderNotFoundException {
      authProvider = null;
    }

    final userEmail = authProvider?.userEmail;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kos Pemilik'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: (authProvider?.isLoading ?? false) ? null : _handleLogout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleAddPressed,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kos'),
      ),
      body: Consumer<KosProvider>(
        builder: (context, provider, _) {
          if (provider.isLoadingOwnerKos) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.hasOwnerError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 52,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      provider.ownerErrorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refreshOwnerKos,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshOwnerKos,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Akun Pemilik Aktif',
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(userEmail ?? 'Pemilik Terautentikasi'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (provider.submitErrorMessage != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        provider.submitErrorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (provider.isOwnerListEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'Belum ada kos milik Anda. Tekan "Tambah Kos" untuk menambahkan.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...List.generate(provider.ownerKosList.length, (index) {
                    final kos = provider.ownerKosList[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == provider.ownerKosList.length - 1
                            ? 0
                            : 12,
                      ),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kos.namaKos,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text('${kos.area} • ${kos.tipeKos}'),
                              const SizedBox(height: 6),
                              Text(
                                'Rp${kos.hargaPerBulan} / bulan • Sisa ${kos.jumlahKamar} kamar',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: provider.isSubmittingKos
                                        ? null
                                        : () => _handleEditPressed(kos),
                                    icon: const Icon(Icons.edit_outlined),
                                    label: const Text('Ubah'),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: provider.isSubmittingKos
                                        ? null
                                        : () => _handleDeletePressed(kos),
                                    icon: const Icon(Icons.delete_outline),
                                    label: const Text('Hapus'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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