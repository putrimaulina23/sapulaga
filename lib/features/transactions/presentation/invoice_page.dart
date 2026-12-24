import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/format.dart';
import '../../../core/widgets/state_views.dart';
import '../data/order_repository.dart';
import 'orders_view.dart';

class InvoicePage extends ConsumerWidget {
  const InvoicePage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice')),
      body: ref.watch(orderProvider(id)).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Invoice gagal dimuat.',
                onRetry: () => ref.invalidate(orderProvider(id))),
            data: (o) => ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Image.asset('assets/images/logo_sapulaga.png', height: 100),
                Text('${o['order_number']}\n${orderDate(o)}'),
                Text(paymentOf(o)?['status'] == 'diterima'
                    ? 'LUNAS'
                    : 'BELUM LUNAS'),
                const Divider(),
                Text('Ditagihkan kepada:\n${o['shipping_address']}'),
                const Divider(),
                for (final i in o['order_items'] as List)
                  Text('${i['product_name']}\n${i['quantity']} x '
                      '${rupiah(i['price'] as num)}\n'),
                const Divider(),
                Text('Subtotal: ${rupiah(o['subtotal'] as num)}'),
                Text('Ongkos kirim: ${rupiah(o['shipping_cost'] as num)}'),
                Text('Grand Total: ${rupiah(o['total'] as num)}',
                    style: Theme.of(context).textTheme.headlineMedium),
              ],
            ),
          ),
    );
  }
}
