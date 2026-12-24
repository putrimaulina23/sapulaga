import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/product_image.dart';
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
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 150 + 110 * scale,
      ),
      itemBuilder: (context, i) {
        final p = products[i];
        return Material(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push('/home/product/${p.id}'),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: ProductImage(p.imageUrl)),
                  const SizedBox(height: 8),
                  Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    rupiah(p.price),
                    style: const TextStyle(
                      color: AppColors.pinkDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    p.stock > 0 ? 'Stok ${p.stock}' : 'Stok habis',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.greyText),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
