import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/format.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../payments/data/payment_methods.dart';
import '../../payments/presentation/payment_method_picker.dart';
import '../../products/data/product_repository.dart';
import '../data/order_repository.dart';
import 'orders_view.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  const OrderDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
      if (mounted) {
        ref.invalidate(orderProvider(widget.id));
        ref.invalidate(productsProvider);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(e is PostgrestException
              ? e.message
              : 'Gagal. Periksa internet lalu coba lagi')));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _upload() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
    if (file == null || !mounted) return;
    await _run(() async {
      final client = Supabase.instance.client;
      final lower = file.name.toLowerCase();
      final ext = lower.endsWith('.png')
          ? 'png'
          : lower.endsWith('.webp')
              ? 'webp'
              : 'jpg';
      final path = '${client.auth.currentUser!.id}/${widget.id}-'
          '${DateTime.now().millisecondsSinceEpoch}.$ext';
      await client.storage.from('payment-proofs').uploadBinary(
            path,
            await file.readAsBytes(),
            fileOptions: FileOptions(
                contentType: 'image/${ext == 'jpg' ? 'jpeg' : ext}'),
          );
      await client.rpc<void>('submit_payment',
          params: {'p_order_id': widget.id, 'p_path': path});
    }, 'Bukti terkirim. Menunggu verifikasi admin');
  }

  Future<void> _cancel() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tidak')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, batalkan')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _run(
      () => Supabase.instance.client
          .rpc<void>('cancel_order', params: {'p_order_id': widget.id}),
      'Pesanan dibatalkan',
    );
  }

  Future<void> _choose(String method) => _run(
        () => Supabase.instance.client.rpc<void>('choose_payment',
            params: {'p_order_id': widget.id, 'p_method': method}),
        'Metode pembayaran disimpan',
      );

  Future<void> _confirmCod() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bayar di tempat?'),
        content: const Text('Pesanan langsung diproses.'),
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
    if (yes == true && mounted) await _choose('cod');
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView('Pesanan gagal dimuat.',
            onRetry: () => ref.invalidate(orderProvider(widget.id))),
        data: (o) {
          final status = o['status'] as String;
          final canPay = status == 'menunggu_pembayaran' ||
              status == 'pembayaran_ditolak';
          final reason = paymentOf(o)?['rejection_reason'] as String?;
          final method = o['payment_method'] as String;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(o['order_number'] as String,
                  style: Theme.of(context).textTheme.titleLarge),
              Text('${orderDate(o)}\nStatus: ${statusLabels[status]}'),
              if (reason != null) Text('Alasan ditolak: $reason'),
              const Divider(),
              for (final i in o['order_items'] as List)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${i['product_name']} x${i['quantity']}'),
                  subtitle: Text(i['variant_label'] as String),
                  trailing: Text(rupiah(
                      (i['price'] as num) * (i['quantity'] as num))),
                ),
              const Divider(),
              Text('Metode: ${paymentMethods[method]!.$1}'),
              Text('Dikirim ke:\n${o['shipping_address']}'),
              const SizedBox(height: 12),
              Text('Ongkos kirim: ${rupiah(o['shipping_cost'] as num)}'),
              Text('Total: ${rupiah(o['total'] as num)}',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              if (canPay) ...[
                PaymentMethodPicker(
                  value: method,
                  onChanged: (v) {
                    if (!_busy && v != 'cod') _choose(v);
                    if (!_busy && v == 'cod') _confirmCod();
                  },
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Text(paymentMethods[method]!.$2),
                      if (method == 'qris')
                        Image.asset(
                          'assets/images/qris.png',
                          height: 220,
                          errorBuilder: (_, _, _) => const Text(
                              'Gambar QRIS belum dipasang oleh admin.'),
                        ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                    label: 'Unggah Bukti Pembayaran',
                    busy: _busy,
                    onPressed: _upload),
                TextButton(
                    onPressed: _busy ? null : _cancel,
                    child: const Text('Batalkan Pesanan')),
              ],
              if (status != 'dibatalkan')
                OutlinedButton(
                  onPressed: () =>
                      context.push('/home/order/${widget.id}/invoice'),
                  child: const Text('Lihat Invoice'),
                ),
            ],
          );
        },
      ),
    );
  }
}
