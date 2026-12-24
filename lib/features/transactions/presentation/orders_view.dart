import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../data/order_repository.dart';

String orderDate(Map<String, dynamic> order) => DateFormat('dd/MM/yyyy HH:mm')
    .format(DateTime.parse(order['created_at'] as String).toLocal());

class OrdersView extends ConsumerWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(ordersProvider.future),
      child: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView('Pesanan gagal dimuat.',
            onRetry: () => ref.invalidate(ordersProvider)),
        data: (list) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Riwayat Pesanan',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            if (list.isEmpty) const MessageView('Belum ada pesanan.'),
            for (final o in list) _card(context, ref, o),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, Map<String, dynamic> o) {
    final items = o['order_items'] as List;
    final first = items.firstOrNull as Map<String, dynamic>?;
    final image =
        first?['product_variants']?['products']?['image_url'] as String?;
    final status = o['status'] as String;
    final more = items.length - 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('#${o['order_number']}',
                      style: const TextStyle(fontSize: 12)),
                ),
                Tag(
                  statusLabels[status]!,
                  status == 'selesai'
                      ? Colors.green.shade700
                      : status == 'dibatalkan'
                          ? Colors.red.shade700
                          : Colors.deepOrange,
                ),
              ],
            ),
            const Divider(),
            Row(
              children: [
                SizedBox.square(dimension: 56, child: ProductImage(image)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(first?['product_name'] as String? ?? '-',
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                          '${more > 0 ? '+ $more produk lainnya, ' : ''}'
                          '${orderDate(o)}',
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Pembayaran',
                          style: TextStyle(fontSize: 11)),
                      Text(rupiah(o['total'] as num),
                          style: const TextStyle(
                              color: AppColors.pinkDark,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    await context.push('/home/order/${o['id']}');
                    if (context.mounted) ref.invalidate(ordersProvider);
                  },
                  child: const Text('Detail Pesanan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
