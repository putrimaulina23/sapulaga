import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../data/order_repository.dart';
import 'orders_view.dart';

class InvoicePage extends ConsumerWidget {
  const InvoicePage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget line(String label, num value, {bool bold = false}) {
      final style = TextStyle(
        fontSize: bold ? 17 : 13,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        color: bold ? AppColors.pinkDark : null,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: style)),
          Text(rupiah(value), style: style),
        ]),
      );
    }

    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text('Invoice Resmi')),
      body: ref.watch(orderProvider(id)).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Invoice gagal dimuat.',
                onRetry: () => ref.invalidate(orderProvider(id))),
            data: (o) {
              final paid = paymentOf(o)?['status'] == 'diterima';
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Panel(
                    padding: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Image.asset('assets/images/logo_sapulaga.png',
                              height: 60),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('INV/${o['order_number']}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800)),
                                Text(orderDate(o),
                                    style: const TextStyle(fontSize: 12)),
                                const SizedBox(height: 4),
                                Tag(
                                    paid ? 'LUNAS' : 'BELUM LUNAS',
                                    paid
                                        ? Colors.green.shade700
                                        : Colors.deepOrange),
                              ],
                            ),
                          ),
                        ]),
                        const Divider(height: 28),
                        const Text('DITAGIHKAN KEPADA',
                            style: TextStyle(fontSize: 11)),
                        Text(o['shipping_address'] as String),
                        const Divider(height: 28),
                        for (final i in o['order_items'] as List) ...[
                          Text(i['product_name'] as String,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          line(
                              '${i['quantity']} x ${rupiah(i['price'] as num)}',
                              (i['price'] as num) * (i['quantity'] as num)),
                        ],
                        const Divider(height: 28),
                        line('Subtotal Produk', o['subtotal'] as num),
                        line('Ongkos Kirim', o['shipping_cost'] as num),
                        const Divider(),
                        line('Grand Total', o['total'] as num, bold: true),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }
}
