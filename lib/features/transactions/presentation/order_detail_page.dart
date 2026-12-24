import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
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

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.navy)),
      );

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 17 : 13,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? AppColors.pinkDark : null,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ]),
    );
  }

  List<Widget> _paySection(String method) {
    final (title, info) = paymentMethods[method]!;
    final number = RegExp(r'\d{8,}').firstMatch(info)?.group(0);
    return [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PaymentMethodPicker(
              value: method,
              onChanged: (v) {
                if (_busy) return;
                v == 'cod' ? _confirmCod() : _choose(v);
              },
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lavender,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(info,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  if (number != null)
                    TextButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: number));
                        messenger.showSnackBar(
                            const SnackBar(content: Text('Nomor disalin')));
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Salin Nomor'),
                    ),
                  if (method == 'qris')
                    Image.asset(
                      'assets/images/qris.png',
                      height: 220,
                      errorBuilder: (_, _, _) =>
                          const Text('Gambar QRIS belum dipasang.'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '1. Bayar lewat $title sesuai total tagihan.\n'
              '2. Simpan foto atau tangkapan layar struk.\n'
              '3. Unggah struk di bawah untuk diperiksa admin.',
              style: const TextStyle(fontSize: 12, height: 1.6),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        padding: 16,
        child: Column(
          children: [
            const Icon(Icons.cloud_upload_outlined,
                size: 40, color: AppColors.pinkDark),
            const Text('Format JPG atau PNG, maksimal 5 MB',
                style: TextStyle(fontSize: 12)),
            const SizedBox(height: 10),
            PrimaryButton(
                label: 'Unggah Bukti Pembayaran',
                busy: _busy,
                onPressed: _upload),
          ],
        ),
      ),
      TextButton(
          onPressed: _busy ? null : _cancel,
          child: const Text('Batalkan Pesanan')),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.id));
    final current = order.value;
    return Scaffold(
      appBar:
          AppBar(centerTitle: true, title: const Text('Detail Transaksi')),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView('Pesanan gagal dimuat.',
            onRetry: () => ref.invalidate(orderProvider(widget.id))),
        data: (o) {
          final status = o['status'] as String;
          final canPay = status == 'menunggu_pembayaran' ||
              status == 'pembayaran_ditolak';
          final method = o['payment_method'] as String;
          final reason = paymentOf(o)?['rejection_reason'] as String?;
          final color = status == 'selesai'
              ? Colors.green.shade700
              : status == 'dibatalkan' || status == 'pembayaran_ditolak'
                  ? Colors.red.shade700
                  : Colors.deepOrange;
          return RefreshIndicator(
            onRefresh: () =>
                ref.refresh(orderProvider(widget.id).future),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('#${o['order_number']}',
                          style: const TextStyle(
                              color: AppColors.lavender, fontSize: 12)),
                      Text(rupiah(o['total'] as num),
                          style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Tag(statusLabels[status]!, color),
                        const Spacer(),
                        Text(orderDate(o),
                            style: const TextStyle(
                                color: AppColors.lavender, fontSize: 12)),
                      ]),
                    ],
                  ),
                ),
                if (reason != null) ...[
                  const SizedBox(height: 12),
                  Panel(child: Text('Alasan ditolak: $reason')),
                ],
                const SizedBox(height: 12),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heading('Daftar Produk'),
                      for (final i in o['order_items'] as List)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(children: [
                            SizedBox.square(
                              dimension: 52,
                              child: ProductImage(i['product_variants']
                                  ?['products']?['image_url'] as String?),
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
                                      '${i['variant_label']}\n'
                                      '${i['quantity']} x '
                                      '${rupiah(i['price'] as num)}',
                                      style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                          ]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heading('Informasi Pengiriman'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined,
                              color: AppColors.pinkDark),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(o['shipping_address'] as String)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heading('Rincian Pembayaran'),
                      _row('Metode', paymentMethods[method]!.$1),
                      _row('Subtotal', rupiah(o['subtotal'] as num)),
                      _row('Ongkos Kirim',
                          rupiah(o['shipping_cost'] as num)),
                      const Divider(),
                      _row('Total', rupiah(o['total'] as num), bold: true),
                    ],
                  ),
                ),
                if (canPay) ...[
                  const SizedBox(height: 12),
                  ..._paySection(method),
                ],
              ],
            ),
          );
        },
      ),
      bottomNavigationBar:
          current == null || current['status'] == 'dibatalkan'
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: PrimaryButton(
                      label: 'Lihat Invoice',
                      onPressed: () =>
                          context.push('/home/order/${widget.id}/invoice'),
                    ),
                  ),
                ),
    );
  }
}
