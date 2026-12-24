import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/data/auth_repository.dart';
import '../../products/data/product_repository.dart';
import '../../products/presentation/catalog_view.dart';
import '../../products/presentation/product_grid.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo_sapulaga.png', height: 40),
            const SizedBox(width: 8),
            const Text('SAPULAGA'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keranjang',
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => context.push('/home/cart'),
          ),
        ],
      ),
      body: switch (_tab) {
        0 => _beranda(),
        1 => const CatalogView(),
        _ => _profil(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _beranda() {
    final products = ref.watch(productsProvider);
    final name = Supabase
            .instance.client.auth.currentUser?.userMetadata?['full_name'] ??
        '';
    return RefreshIndicator(
      onRefresh: () => ref.refresh(productsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Halo, $name', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lengkapi Peralatan Olahragamu.',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => setState(() => _tab = 1),
                  child: const Text('Belanja Sekarang'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Produk Terbaru',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView(
              'Produk gagal dimuat.',
              onRetry: () => ref.invalidate(productsProvider),
            ),
            data: (list) => list.isEmpty
                ? const MessageView('Belum ada produk.')
                : ProductGrid(list.take(4).toList()),
          ),
        ],
      ),
    );
  }

  Widget _profil() {
    final user = Supabase.instance.client.auth.currentUser;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(user?.userMetadata?['full_name'] as String? ?? ''),
          subtitle: Text(user?.email ?? ''),
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Keluar dari Akun'),
          onTap: () => ref.read(authRepositoryProvider).signOut(),
        ),
      ],
    );
  }
}
