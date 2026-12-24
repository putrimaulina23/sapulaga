import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_controller.dart';
import '../data/auth_repository.dart';

class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: Center(
        child: ListenableBuilder(
          listenable: auth,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo_sapulaga.png', height: 160),
              const SizedBox(height: 24),
              if (auth.loading)
                const CircularProgressIndicator()
              else ...[
                const Text('Gagal memuat profil. Periksa internet.'),
                TextButton(
                  onPressed: auth.loadRole,
                  child: const Text('Coba lagi'),
                ),
                TextButton(
                  onPressed: () => ref.read(authRepositoryProvider).signOut(),
                  child: const Text('Keluar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
