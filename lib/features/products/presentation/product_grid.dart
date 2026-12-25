import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/ui.dart';
import '../../cart/data/cart_repository.dart';
import '../domain/product.dart';

class ProductGrid extends StatelessWidget {
  const ProductGrid(this.products, {super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.sizeOf(context).width > 600 ? 3 : 2;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 175 + 120 * scale,
      ),
      itemBuilder: (_, i) => ProductCard(products[i]),
    );
  }
}

class ProductCard extends ConsumerWidget {
  const ProductCard(this.product, {super.key});

  final Product product;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    // Kalau ada beberapa ukuran/warna, pembeli harus memilih dulu
    if (product.variants.length != 1) {
      context.push('/home/product/${product.id}');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(cartRepositoryProvider).add(product.variants.first, 1);
      ref.invalidate(cartProvider);
      messenger.showSnackBar(
          const SnackBar(content: Text('Masuk ke keranjang')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal menambahkan. Coba lagi')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = product.stock;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/home/product/${product.id}'),
      child: Panel(
        padding: 8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  const SizedBox(width: double.infinity),
                  Positioned.fill(child: ProductImage(product.imageUrl)),
                  Tag(
                    stock == 0
                        ? 'Habis'
                        : stock < 10
                            ? 'Stok Terbatas'
                            : 'Tersedia',
                    stock < 10 ? Colors.deepOrange : Colors.green.shade700,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700),
            ),
            Text(
              rupiah(product.price),
              style: const TextStyle(
                color: AppColors.pinkDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: stock == 0 ? null : () => _add(context, ref),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.pinkDark),
                icon: const Icon(Icons.add_shopping_cart, size: 16),
                label: const Text('Tambah'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
