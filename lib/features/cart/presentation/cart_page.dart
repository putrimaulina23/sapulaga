import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/state_views.dart';
import '../data/cart_repository.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  bool _busy = false;

  Future<void> _change(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (mounted) await ref.refresh(cartProvider.future);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal mengubah keranjang')),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _remove(CartItem item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text(item.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await _change(() => ref.read(cartRepositoryProvider).remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final items = cart.value ?? [];
    final total =
        items.fold<num>(0, (sum, i) => sum + i.price * i.quantity);
    final repo = ref.read(cartRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang Belanja')),
      body: cart.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView(
          'Keranjang gagal dimuat.',
          onRetry: () => ref.invalidate(cartProvider),
        ),
        data: (list) => list.isEmpty
            ? const MessageView('Keranjang masih kosong.')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final item in list)
                    Card(
                      color: AppColors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            SizedBox.square(
                                dimension: 72,
                                child: ProductImage(item.imageUrl)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name),
                                  Text(item.variant.label,
                                      style: const TextStyle(fontSize: 12)),
                                  Text(rupiah(item.price)),
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Kurangi',
                                        icon: const Icon(Icons.remove),
                                        onPressed: item.quantity > 1
                                            ? () => _change(() =>
                                                repo.setQuantity(item.id,
                                                    item.quantity - 1))
                                            : null,
                                      ),
                                      Text('${item.quantity}'),
                                      IconButton(
                                        tooltip: 'Tambah',
                                        icon: const Icon(Icons.add),
                                        onPressed:
                                            item.quantity < item.variant.stock
                                                ? () => _change(() =>
                                                    repo.setQuantity(item.id,
                                                        item.quantity + 1))
                                                : null,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _remove(item),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
      bottomNavigationBar: items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Total: ${rupiah(total)}',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
    );
  }
}
