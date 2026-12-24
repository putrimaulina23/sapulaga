import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../data/cart_repository.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final _unchecked = <String>{};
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
          const SnackBar(content: Text('Gagal mengubah keranjang')));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _remove(List<CartItem> items) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${items.length} produk?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final repo = ref.read(cartRepositoryProvider);
    await _change(() async {
      for (final item in items) {
        await repo.remove(item.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final items = cart.value ?? [];
    final chosen = items.where((i) => !_unchecked.contains(i.id)).toList();
    final total = chosen.fold<num>(0, (sum, i) => sum + i.price * i.quantity);
    final repo = ref.read(cartRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Keranjang Belanja (${items.length})'),
      ),
      body: cart.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView('Keranjang gagal dimuat.',
            onRetry: () => ref.invalidate(cartProvider)),
        data: (list) => list.isEmpty
            ? const MessageView('Keranjang masih kosong.')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: chosen.length == list.length,
                        onChanged: (v) => setState(() {
                          _unchecked.clear();
                          if (v != true) {
                            _unchecked.addAll(list.map((i) => i.id));
                          }
                        }),
                      ),
                      const Expanded(child: Text('Pilih Semua')),
                      TextButton(
                        onPressed:
                            chosen.isEmpty ? null : () => _remove(chosen),
                        child: const Text('Hapus Terpilih'),
                      ),
                    ],
                  ),
                  for (final item in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        padding: 8,
                        child: Row(
                          children: [
                            Checkbox(
                              value: !_unchecked.contains(item.id),
                              onChanged: (v) => setState(() => v == true
                                  ? _unchecked.remove(item.id)
                                  : _unchecked.add(item.id)),
                            ),
                            SizedBox.square(
                                dimension: 64,
                                child: ProductImage(item.imageUrl)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(item.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus',
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => _remove([item]),
                                      ),
                                    ],
                                  ),
                                  Text(item.variant.label,
                                      style: const TextStyle(fontSize: 12)),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    children: [
                                      Text(
                                        rupiah(item.price),
                                        style: const TextStyle(
                                          color: AppColors.pinkDark,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      QuantityStepper(
                                        value: item.quantity,
                                        max: item.variant.stock,
                                        onChanged: (v) => _change(() =>
                                            repo.setQuantity(item.id, v)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Panel(
                    child: Column(
                      children: [
                        Row(children: [
                          Expanded(
                              child:
                                  Text('Subtotal (${chosen.length} Produk)')),
                          Text(rupiah(total)),
                        ]),
                        const SizedBox(height: 6),
                        const Row(children: [
                          Expanded(child: Text('Ongkos Kirim')),
                          Text('Dihitung di checkout'),
                        ]),
                      ],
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
                child: PrimaryButton(
                  label: chosen.isEmpty
                      ? 'Pilih produk dulu'
                      : 'Lanjut ke Checkout',
                  busy: _busy,
                  onPressed: () {
                    if (chosen.isEmpty) return;
                    context.push('/home/checkout',
                        extra: [for (final i in chosen) i.id]);
                  },
                ),
              ),
            ),
    );
  }
}
