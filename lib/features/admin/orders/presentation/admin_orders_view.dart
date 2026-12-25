import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/product_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../../payments/data/payment_methods.dart';
import '../../../transactions/data/order_repository.dart';
import '../../../transactions/presentation/orders_view.dart';
import '../../payments/presentation/payments_page.dart';
import '../../shared/admin_data.dart';
import '../../shared/admin_ui.dart';

final adminOrdersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db
      .from('orders')
      .select('*, order_items(*, product_variants(products(image_url))), '
          'payments(*), profiles(full_name, phone)')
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
              return Column(children: [for (final o in list) _card(o)]);
            },
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> o) {
    final status = o['status'] as String;
    final count = (o['order_items'] as List).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        padding: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('#${o['order_number']}',
                    style: const TextStyle(fontSize: 12)),
              ),
              Tag(statusLabels[status]!, statusColor(status)),
            ]),
            const SizedBox(height: 6),
            Text(o['profiles']?['full_name'] as String? ?? '-',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800)),
            Text('$count produk, total ${rupiah(o['total'] as num)}',
                style: const TextStyle(fontSize: 12)),
            const Divider(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AdminOrderPage(o['id'] as String),
                    ),
                  );
                  if (mounted) ref.invalidate(adminOrdersProvider);
                },
                child: const Text('Kelola Pesanan'),
              ),
            ),
          ],
        ),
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
    if (o == null) {
      return Scaffold(
        appBar: adminBar('Detail Pesanan'),
        body: Center(
          child: orders.isLoading
              ? const CircularProgressIndicator()
              : const MessageView('Pesanan tidak ditemukan.'),
        ),
      );
    }
    final payment = paymentOf(o);
    final status = o['status'] as String;
    final next = switch (status) {
      'diproses' => ('dikirim', 'Tandai Dikirim'),
      'dikirim' => ('selesai', 'Tandai Selesai'),
      _ => null,
    };
    final canCancel =
        !const ['selesai', 'dikirim', 'dibatalkan'].contains(status);

    return Scaffold(
      appBar: adminBar('Detail Pesanan'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            padding: 16,
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Text('#${o['order_number']}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                Tag(statusLabels[status]!, statusColor(status)),
              ]),
              const Divider(),
              InfoRow('Tanggal', orderDate(o)),
              InfoRow('Metode',
                  paymentMethods[o['payment_method']]?.$1 ?? '-'),
              InfoRow('Total Bayar', rupiah(o['total'] as num),
                  strong: true),
            ]),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(Icons.person_outline, 'Pelanggan'),
                Text('${o['profiles']?['full_name']} '
                    '(${o['profiles']?['phone'] ?? '-'})'),
                const Divider(height: 24),
                const SectionTitle(
                    Icons.location_on_outlined, 'Alamat Pengiriman'),
                Text(o['shipping_address'] as String),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                    Icons.shopping_bag_outlined, 'Daftar Produk'),
                for (final i in o['order_items'] as List)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      SizedBox.square(
                        dimension: 52,
                        child: ProductImage(i['product_variants']?['products']
                            ?['image_url'] as String?),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(i['product_name'] as String,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                              '${i['variant_label']}\n${i['quantity']} x '
                              '${rupiah(i['price'] as num)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                const Divider(),
                InfoRow('Subtotal', rupiah(o['subtotal'] as num)),
                InfoRow('Ongkos Kirim', rupiah(o['shipping_cost'] as num)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (payment != null)
            OutlinedButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        VerifyPaymentPage(payment['id'] as String),
                  ),
                );
                if (mounted) ref.invalidate(adminOrdersProvider);
              },
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Periksa Bukti Pembayaran'),
            ),
          if (canCancel)
            TextButton(
              onPressed: _busy ? null : () => _set('dibatalkan'),
              child: const Text('Batalkan Pesanan'),
            ),
        ],
      ),
      bottomNavigationBar: next == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                    label: next.$2, busy: _busy, onPressed: () => _set(next.$1)),
              ),
            ),
    );
  }
}
