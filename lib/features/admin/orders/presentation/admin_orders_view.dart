import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../../payments/data/payment_methods.dart';
import '../../../transactions/data/order_repository.dart';
import '../../../transactions/presentation/orders_view.dart';
import '../../payments/presentation/payments_page.dart';
import '../../shared/admin_data.dart';

final adminOrdersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db
      .from('orders')
      .select('*, order_items(*), payments(*), profiles(full_name, phone)')
      .order('created_at', ascending: false);
});

class AdminOrdersView extends ConsumerStatefulWidget {
  const AdminOrdersView({super.key});

  @override
  ConsumerState<AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends ConsumerState<AdminOrdersView> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(adminOrdersProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminOrdersProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pesanan Pelanggan',
              style: Theme.of(context).textTheme.headlineMedium),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              Pill(
                  label: 'Semua',
                  selected: _status == null,
                  onTap: () => setState(() => _status = null)),
              for (final s in statusLabels.entries)
                Pill(
                    label: s.value,
                    selected: _status == s.key,
                    onTap: () => setState(() => _status = s.key)),
            ]),
          ),
          const SizedBox(height: 8),
          orders.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Pesanan gagal dimuat.',
                onRetry: () => ref.invalidate(adminOrdersProvider)),
            data: (all) {
              final list = all
                  .where((o) => _status == null || o['status'] == _status)
                  .toList();
              if (list.isEmpty) return const MessageView('Belum ada pesanan.');
              return Column(children: [
                for (final o in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      padding: 0,
                      child: ListTile(
                        title: Text('#${o['order_number']}'),
                        subtitle: Text('${o['profiles']?['full_name']}\n'
                            '${rupiah(o['total'] as num)}  '
                            '${statusLabels[o['status']]}'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AdminOrderPage(o['id'] as String),
                            ),
                          );
                          if (context.mounted) {
                            ref.invalidate(adminOrdersProvider);
                          }
                        },
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ],
      ),
    );
  }
}

class AdminOrderPage extends ConsumerStatefulWidget {
  const AdminOrderPage(this.id, {super.key});

  final String id;

  @override
  ConsumerState<AdminOrderPage> createState() => _AdminOrderPageState();
}

class _AdminOrderPageState extends ConsumerState<AdminOrderPage> {
  bool _busy = false;

  Future<void> _set(String status) async {
    final messenger = ScaffoldMessenger.of(context);
    if (status == 'dibatalkan') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batalkan pesanan?'),
          content: const Text('Stok akan dikembalikan.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Tidak')),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Ya')),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await db.rpc<void>('set_order_status',
          params: {'p_order_id': widget.id, 'p_status': status});
      showMessage(messenger, 'Status diperbarui');
      if (mounted) ref.invalidate(adminOrdersProvider);
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(adminOrdersProvider);
    final o = orders.value?.where((e) => e['id'] == widget.id).firstOrNull;
    final payment = o == null ? null : paymentOf(o);
    final status = o?['status'] as String?;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: o == null
          ? Center(
              child: orders.isLoading
                  ? const CircularProgressIndicator()
                  : const MessageView('Pesanan tidak ditemukan.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Panel(
                  padding: 16,
                  child: Text(
                    '#${o['order_number']}\n${orderDate(o)}\n'
                    'Status: ${statusLabels[status]}\n'
                    'Metode: ${paymentMethods[o['payment_method']]?.$1}',
                  ),
                ),
                const SizedBox(height: 10),
                Panel(
                  padding: 16,
                  child: Text('${o['profiles']?['full_name']} '
                      '(${o['profiles']?['phone'] ?? '-'})\n\n'
                      'Dikirim ke:\n${o['shipping_address']}'),
                ),
                const SizedBox(height: 10),
                for (final i in o['order_items'] as List)
                  ListTile(
                    title: Text('${i['product_name']} x${i['quantity']}'),
                    subtitle: Text(i['variant_label'] as String),
                    trailing: Text(rupiah(
                        (i['price'] as num) * (i['quantity'] as num))),
                  ),
                Text('Total: ${rupiah(o['total'] as num)}',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                if (payment != null)
                  FilledButton.tonal(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              VerifyPaymentPage(payment['id'] as String),
                        ),
                      );
                      if (mounted) ref.invalidate(adminOrdersProvider);
                    },
                    child: const Text('Periksa Bukti Pembayaran'),
                  ),
                if (status == 'diproses')
                  FilledButton(
                    onPressed: _busy ? null : () => _set('dikirim'),
                    child: const Text('Tandai Dikirim'),
                  ),
                if (status == 'dikirim')
                  FilledButton(
                    onPressed: _busy ? null : () => _set('selesai'),
                    child: const Text('Tandai Selesai'),
                  ),
                if (status != 'selesai' &&
                    status != 'dikirim' &&
                    status != 'dibatalkan')
                  TextButton(
                    onPressed: _busy ? null : () => _set('dibatalkan'),
                    child: const Text('Batalkan Pesanan'),
                  ),
              ],
            ),
    );
  }
}
