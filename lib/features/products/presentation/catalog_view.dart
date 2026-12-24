import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/state_views.dart';
import '../data/product_repository.dart';
import 'product_grid.dart';

class CatalogView extends ConsumerStatefulWidget {
  const CatalogView({super.key});

  @override
  ConsumerState<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends ConsumerState<CatalogView> {
  String _query = '';
  String? _category;
  String _sort = 'baru';

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? [];

    return RefreshIndicator(
      onRefresh: () => ref.refresh(productsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Cari sepatu, raket, bola...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in [
                  {'id': null, 'name': 'Semua'},
                  ...categories,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c['name'] as String),
                      selected: _category == c['id'],
                      onSelected: (_) =>
                          setState(() => _category = c['id'] as String?),
                    ),
                  ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: DropdownButton<String>(
              value: _sort,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'baru', child: Text('Terbaru')),
                DropdownMenuItem(value: 'murah', child: Text('Termurah')),
                DropdownMenuItem(value: 'mahal', child: Text('Termahal')),
              ],
              onChanged: (v) => setState(() => _sort = v!),
            ),
          ),
          products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView(
              'Produk gagal dimuat.',
              onRetry: () => ref.invalidate(productsProvider),
            ),
            data: (all) {
              final list = all
                  .where((p) =>
                      p.name.toLowerCase().contains(_query) &&
                      (_category == null || p.categoryId == _category))
                  .toList();
              if (_sort == 'murah') {
                list.sort((a, b) => a.price.compareTo(b.price));
              }
              if (_sort == 'mahal') {
                list.sort((a, b) => b.price.compareTo(a.price));
              }
              if (list.isEmpty) {
                return const MessageView('Produk tidak ditemukan.');
              }
              return ProductGrid(list);
            },
          ),
        ],
      ),
    );
  }
}
