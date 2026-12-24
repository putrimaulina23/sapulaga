import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../cart/data/cart_repository.dart';
import '../data/product_repository.dart';
import '../domain/product.dart';

class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  Variant? _selected;
  int _quantity = 1;
  bool _busy = false;

  Future<void> _add(Variant variant) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(cartRepositoryProvider).add(variant, _quantity);
      messenger.showSnackBar(
        const SnackBar(content: Text('Masuk ke keranjang')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menambahkan. Coba lagi')),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final product =
        products.value?.where((p) => p.id == widget.id).firstOrNull;
    final variant = product?.variants
            .where((v) => v.id == _selected?.id)
            .firstOrNull ??
        product?.variants.where((v) => v.stock > 0).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        actions: [
          IconButton(
            tooltip: 'Keranjang',
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => context.push('/home/cart'),
          ),
        ],
      ),
      body: product == null
          ? Center(
              child: products.isLoading
                  ? const CircularProgressIndicator()
                  : const MessageView('Produk tidak tersedia.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  height: 260,
                  color: AppColors.white,
                  child: ProductImage(product.imageUrl),
                ),
                const SizedBox(height: 16),
                Text(product.name,
                    style: Theme.of(context).textTheme.headlineMedium),
                Text(
                  rupiah(product.price),
                  style: const TextStyle(
                    fontSize: 22,
                    color: AppColors.pinkDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Pilih ukuran / warna'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final v in product.variants)
                      ChoiceChip(
                        label: Text(v.label.isEmpty ? 'Standar' : v.label),
                        selected: variant?.id == v.id,
                        onSelected: v.stock == 0
                            ? null
                            : (_) => setState(() {
                                  _selected = v;
                                  _quantity = 1;
                                }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(variant == null
                          ? 'Stok habis'
                          : 'Stok ${variant.stock}'),
                    ),
                    IconButton(
                      tooltip: 'Kurangi',
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$_quantity'),
                    IconButton(
                      tooltip: 'Tambah',
                      onPressed:
                          variant != null && _quantity < variant.stock
                              ? () => setState(() => _quantity++)
                              : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(product.description),
              ],
            ),
      bottomNavigationBar: variant == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  label: 'Tambah ke Keranjang',
                  busy: _busy,
                  onPressed: () => _add(variant),
                ),
              ),
            ),
    );
  }
}
