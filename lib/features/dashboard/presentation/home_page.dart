import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../../cart/data/cart_repository.dart';
import '../../events/data/event_repository.dart';
import '../../events/presentation/event_card.dart';
import '../../events/presentation/events_view.dart';
import '../../products/data/product_repository.dart';
import '../../products/presentation/catalog_view.dart';
import '../../products/presentation/product_grid.dart';
import '../../profile/presentation/profile_view.dart';
import '../../transactions/presentation/orders_view.dart';

/// nama kategori: (ikon, foto)
const _sports = <String, (IconData, String)>{
  'Sepak Bola': (Icons.sports_soccer, 'sepakbola'),
  'Basket': (Icons.sports_basketball, 'basket'),
  'Badminton': (Icons.sports_tennis, 'badminton'),
  'Voli': (Icons.sports_volleyball, 'voli'),
  'Running': (Icons.directions_run, 'running'),
  'Fitness': (Icons.fitness_center, 'fitness'),
  'Renang': (Icons.pool, ''),
};

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;
  String? _category;
  bool _search = false;

  void _openCatalog({String? category, bool search = false}) => setState(() {
        _category = category;
        _search = search;
        _tab = 1;
      });

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(cartProvider).value?.length ?? 0;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        titleSpacing: 12,
        title: Row(
          children: [
            Image.asset('assets/images/logo_sapulaga.png', height: 36),
            const SizedBox(width: 6),
            const Flexible(
              child: Text(
                'SAPULAGA',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/home/notifications'),
          ),
          IconButton(
            tooltip: 'Keranjang',
            icon: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            onPressed: () => context.push('/home/cart'),
          ),
          IconButton(
            tooltip: 'Profil',
            icon: const CircleAvatar(
                radius: 15, child: Icon(Icons.person, size: 18)),
            onPressed: () => setState(() => _tab = 4),
          ),
        ],
      ),
      body: switch (_tab) {
        0 => _beranda(),
        1 => CatalogView(
            key: ValueKey('$_category-$_search'),
            initialCategory: _category,
            autofocus: _search,
          ),
        2 => const EventsView(),
        3 => const OrdersView(),
        _ => ProfileView(onOrders: () => setState(() => _tab = 3)),
      },
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.lavender,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() {
          _category = null;
          _search = false;
          _tab = i;
        }),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
          NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined), label: 'Event'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _title(String text, [VoidCallback? onAll]) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
            if (onAll != null)
              TextButton(onPressed: onAll, child: const Text('Lihat Semua')),
          ],
        ),
      );

  Widget _beranda() {
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? [];
    final sorted = [...categories]..sort((a, b) {
        final order = _sports.keys.toList();
        return order.indexOf(a['name'] as String)
            .compareTo(order.indexOf(b['name'] as String));
      });

    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(categoriesProvider);
        ref.invalidate(eventsProvider);
        return ref.refresh(productsProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          TextField(
            readOnly: true,
            onTap: () => _openCatalog(search: true),
            decoration: const InputDecoration(
              hintText: 'Cari perlengkapan olahraga...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          _title('Kategori Olahraga', _openCatalog),
          Wrap(
            runSpacing: 8,
            children: [
              for (final c in sorted)
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 28) / 5,
                  child: InkWell(
                    onTap: () => _openCatalog(category: c['id'] as String),
                    child: Column(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.lavender,
                          child: Icon(
                            _sports[c['name']]?.$1 ?? Icons.sports,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(c['name'] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.navy, Color(0xFF2B2260)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Tag('SPORTS SALE', AppColors.coral),
                const SizedBox(height: 8),
                const Text(
                  'Lengkapi Peralatan\nOlahragamu.',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _openCatalog,
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.pinkDark),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Belanja Sekarang'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final f in const [
                (Icons.verified_outlined, 'Produk\nBerkualitas'),
                (Icons.local_shipping_outlined, 'Pengiriman\nAman'),
                (Icons.payments_outlined, 'Pembayaran\nMudah'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Panel(
                      padding: 8,
                      child: Column(
                        children: [
                          Icon(f.$1, color: AppColors.pinkDark),
                          Text(f.$2,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          _title('Jelajahi Cabang Olahraga'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.2,
            children: [
              for (final c in sorted)
                if ((_sports[c['name']]?.$2 ?? '').isNotEmpty)
                  _sportTile(c),
            ],
          ),
          _title('Produk Unggulan', _openCatalog),
          products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Produk gagal dimuat.',
                onRetry: () => ref.invalidate(productsProvider)),
            data: (list) => list.isEmpty
                ? const MessageView('Belum ada produk.')
                : ProductGrid(list.take(4).toList()),
          ),
          _title('Event Olahraga Mendatang', () => setState(() => _tab = 2)),
          ...(ref.watch(eventsProvider).value ?? [])
              .where((e) => e.open)
              .take(1)
              .map(EventCard.new),
        ],
      ),
    );
  }

  Widget _sportTile(Map<String, dynamic> c) {
    return GestureDetector(
      onTap: () => _openCatalog(category: c['id'] as String),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/sports/${_sports[c['name']]!.$2}.jpg',
              fit: BoxFit.cover,
            ),
            ColoredBox(color: AppColors.navy.withValues(alpha: 0.45)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (c['name'] as String).toUpperCase(),
                    style: const TextStyle(
                        color: AppColors.white, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  const Tag('Lihat Produk', AppColors.pinkDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
