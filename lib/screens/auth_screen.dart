import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';

/// Halaman autentikasi (login, register, dan logout) untuk pemilik kos.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegisterMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider authProvider) async {
    final email = _emailController.text;
    final password = _passwordController.text;

    final success = _isRegisterMode
        ? await authProvider.register(email: email, password: password)
        : await authProvider.login(email: email, password: password);

    if (!mounted || !success) {
      return;
    }

    final message = _isRegisterMode
        ? 'Akun pemilik berhasil didaftarkan.'
        : 'Berhasil masuk sebagai pemilik kos.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _handleLogout(AuthProvider authProvider) async {
    try {
      context.read<KosProvider>().clearOwnerKos();
    } on ProviderNotFoundException {
      // Abaikan jika KosProvider tidak terpasang di test terisolasi.
    }

    final success = await authProvider.logout();
    if (!mounted || !success) {
      return;
    }

    _emailController.clear();
    _passwordController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Anda telah keluar dari akun pemilik.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Pemilik Kos'),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          if (authProvider.isAuthenticated) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Masuk sebagai Pemilik',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          authProvider.userEmail ?? '-',
                          textAlign: TextAlign.center,
                        ),
                        if (authProvider.errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            authProvider.errorMessage!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: authProvider.isLoading
                              ? null
                              : () => _handleLogout(authProvider),
                          icon: authProvider.isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.logout),
                          label: const Text('Keluar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                _isRegisterMode ? 'Daftar Akun Pemilik' : 'Masuk Pemilik Kos',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pencari kos tetap dapat melihat daftar & detail kos tanpa login.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onChanged: (_) => authProvider.clearError(),
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'pemilik@example.com',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => authProvider.clearError(),
                onSubmitted: (_) {
                  if (!authProvider.isLoading) {
                    _submit(authProvider);
                  }
                },
                decoration: const InputDecoration(
                  labelText: 'Kata Sandi',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              if (authProvider.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  authProvider.errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed:
                    authProvider.isLoading ? null : () => _submit(authProvider),
                child: authProvider.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isRegisterMode ? 'Daftar' : 'Masuk'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: authProvider.isLoading
                    ? null
                    : () {
                        authProvider.clearError();
                        setState(() {
                          _isRegisterMode = !_isRegisterMode;
                        });
                      },
                child: Text(
                  _isRegisterMode
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun pemilik? Daftar',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}