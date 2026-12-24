import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../core/widgets/product_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../categories/presentation/admin_categories_page.dart';
import '../../shared/admin_data.dart';
import 'product_form_page.dart';

class AdminProductsView extends ConsumerStatefulWidget {
  const AdminProductsView({super.key});

  @override
  ConsumerState<AdminProductsView> createState() => _AdminProductsViewState();
}

class _AdminProductsViewState extends ConsumerState<AdminProductsView> {
  String _query = '';

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) ref.invalidate(adminProductsProvider);
  }

  Future<void> _delete(Map<String, dynamic> p) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, p['name'] as String)) return;
    try {
      await db.from('products').delete().eq('id', p['id'] as String);
      showMessage(messenger, 'Produk dihapus');
      if (mounted) ref.invalidate(adminProductsProvider);
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(adminProductsProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminProductsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Daftar Produk',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton.icon(
              onPressed: () => _open(const ProductFormPage()),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Produk'),
            ),
            OutlinedButton(
              onPressed: () => _open(const AdminCategoriesPage()),
              child: const Text('Kelola Kategori'),
            ),
          ]),
          const SizedBox(height: 8),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Cari nama produk...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 10),
          products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Produk gagal dimuat.',
                onRetry: () => ref.invalidate(adminProductsProvider)),
            data: (all) {
              final list = all
                  .where((p) =>
                      (p['name'] as String).toLowerCase().contains(_query))
                  .toList();
              if (list.isEmpty) {
                return const MessageView('Produk tidak ditemukan.');
              }
              return Column(
                children: [for (final p in list) _card(p)],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> p) {
    final stock = (p['product_variants'] as List)
        .fold<int>(0, (sum, v) => sum + (v['stock'] as int));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        padding: 8,
        child: Row(children: [
          SizedBox.square(
              dimension: 64,
              child: ProductImage(p['image_url'] as String?)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p['categories']?['name'] as String? ?? 'Tanpa kategori',
                    style: const TextStyle(fontSize: 11)),
                Text(p['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '${rupiah(p['price'] as num)}  Stok: $stock'
                  '${p['is_active'] as bool ? '' : '  (nonaktif)'}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _open(ProductFormPage(product: p)),
          ),
          IconButton(
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _delete(p),
          ),
        ]),
      ),
    );
  }
}
