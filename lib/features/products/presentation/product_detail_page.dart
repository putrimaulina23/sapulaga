import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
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

  Future<void> _submit(Variant variant, {required bool buyNow}) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final itemId = await ref
          .read(cartRepositoryProvider)
          .add(variant, _quantity, replace: buyNow);
      if (!mounted) return;
      ref.invalidate(cartProvider);
      if (buyNow) {
        router.push('/home/checkout', extra: <String>[itemId]);
      } else {
        messenger.showSnackBar(
            const SnackBar(content: Text('Masuk ke keranjang')));
      }
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal menambahkan. Coba lagi')));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final product = products.value?.where((p) => p.id == widget.id).firstOrNull;
    final variants = product?.variants ?? <Variant>[];
    final variant = variants.where((v) => v.id == _selected?.id).firstOrNull ??
        variants.where((v) => v.stock > 0).firstOrNull;
    final category = (ref.watch(categoriesProvider).value ?? [])
        .where((c) => c['id'] == product?.categoryId)
        .firstOrNull;
    final colors = {for (final v in variants) v.color}..remove('');
    final color = variant?.color ?? '';
    final sizes = variants.where((v) => v.color == color && v.size != '');

    void select(Variant? v) {
      if (v == null) return;
      setState(() {
        _selected = v;
        _quantity = 1;
      });
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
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
                Panel(
                  child: SizedBox(
                      height: 240, child: ProductImage(product.imageUrl)),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (category != null)
                      Tag(category['name'] as String, AppColors.pinkDark),
                    const Spacer(),
                    Tag('Stok: ${variant?.stock ?? 0}', Colors.green.shade700),
                  ],
                ),
                const SizedBox(height: 8),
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
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (colors.isNotEmpty) ...[
                        const Text('Pilih Warna'),
                        Wrap(
                          children: [
                            for (final c in colors)
                              Pill(
                                label: c,
                                selected: c == color,
                                onTap: () => select(variants
                                    .where((v) => v.color == c && v.stock > 0)
                                    .firstOrNull),
                              ),
                          ],
                        ),
                      ],
                      if (sizes.isNotEmpty) ...[
                        const Text('Pilih Ukuran'),
                        Wrap(
                          children: [
                            for (final v in sizes)
                              Pill(
                                label: v.size,
                                selected: v.id == variant?.id,
                                onTap: v.stock == 0 ? null : () => select(v),
                              ),
                          ],
                        ),
                      ],
                      const Divider(),
                      Row(
                        children: [
                          const Expanded(child: Text('Jumlah')),
                          QuantityStepper(
                            value: _quantity,
                            max: variant?.stock ?? 1,
                            onChanged: (v) => setState(() => _quantity = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Deskripsi Produk',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(product.description),
              ],
            ),
      bottomNavigationBar: variant == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _submit(variant, buyNow: false),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        icon: const Icon(Icons.shopping_cart_outlined),
                        label: const Text('Keranjang'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _submit(variant, buyNow: true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.pinkDark,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Beli Sekarang'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
