import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../data/product_repository.dart';
import 'product_grid.dart';

class CatalogView extends ConsumerStatefulWidget {
  const CatalogView({super.key, this.initialCategory, this.autofocus = false});

  final String? initialCategory;
  final bool autofocus;

  @override
  ConsumerState<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends ConsumerState<CatalogView> {
  String _query = '';
  late String? _category = widget.initialCategory;
  String _sort = 'baru';

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? [];
    final list = (products.value ?? [])
        .where((p) =>
            p.name.toLowerCase().contains(_query) &&
            (_category == null || p.categoryId == _category))
        .toList();
    if (_sort == 'murah') list.sort((a, b) => a.price.compareTo(b.price));
    if (_sort == 'mahal') list.sort((a, b) => b.price.compareTo(a.price));

    return RefreshIndicator(
      onRefresh: () => ref.refresh(productsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Katalog Produk',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          TextField(
            autofocus: widget.autofocus,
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
                Pill(
                  label: 'Semua',
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                for (final c in categories)
                  Pill(
                    label: c['name'] as String,
                    selected: _category == c['id'],
                    onTap: () =>
                        setState(() => _category = c['id'] as String),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text('Menampilkan ${list.length} produk',
                    style: const TextStyle(fontSize: 12)),
              ),
              DropdownButton<String>(
                value: _sort,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'baru', child: Text('Terbaru')),
                  DropdownMenuItem(value: 'murah', child: Text('Termurah')),
                  DropdownMenuItem(value: 'mahal', child: Text('Termahal')),
                ],
                onChanged: (v) => setState(() => _sort = v!),
              ),
            ],
          ),
          if (products.isLoading && !products.hasValue)
            const Center(child: CircularProgressIndicator())
          else if (products.hasError && !products.hasValue)
            MessageView('Produk gagal dimuat.',
                onRetry: () => ref.invalidate(productsProvider))
          else if (list.isEmpty)
            const MessageView('Produk tidak ditemukan.')
          else
            ProductGrid(list),
        ],
      ),
    );
  }
}
