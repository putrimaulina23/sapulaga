import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/ui.dart';
import '../../cart/data/cart_repository.dart';
import '../../products/data/product_repository.dart';
import '../../payments/data/payment_methods.dart';
import '../data/checkout_repository.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key, this.itemIds});

  /// null = semua isi keranjang
  final List<String>? itemIds;

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _requestId = newRequestId();
  String? _addressId;
  String _method = 'bca';
  bool _busy = false;

  Future<void> _order(String addressId) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final id = await Supabase.instance.client.rpc<String>('create_order',
          params: {
        'p_address_id': addressId,
        'p_request_id': _requestId,
        'p_item_ids': widget.itemIds,
      });
      try {
        await Supabase.instance.client.rpc<void>('choose_payment',
            params: {'p_order_id': id, 'p_method': _method});
      } catch (_) {
        messenger.showSnackBar(const SnackBar(
            content: Text('Pilih ulang metode di detail pesanan')));
      }
      if (!mounted) return;
      ref.invalidate(productsProvider);
      ref.invalidate(cartProvider);
      router.go('/home/order/$id');
    } catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(e is PostgrestException
              ? e.message
              : 'Gagal membuat pesanan. Periksa internet')));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final addresses = ref.watch(addressesProvider).value ?? [];
    final items = (ref.watch(cartProvider).value ?? [])
        .where((i) => widget.itemIds?.contains(i.id) ?? true)
        .toList();
    final selected =
        addresses.where((a) => a['id'] == _addressId).firstOrNull ??
            addresses.firstOrNull;
    final subtotal =
        items.fold<num>(0, (sum, i) => sum + i.price * i.quantity);

    Widget row(String label, num value, {Widget? leading}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            SizedBox.square(dimension: 40, child: leading),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
            Text(rupiah(value), style: const TextStyle(fontSize: 13)),
          ]),
        );

    Widget heading(IconData icon, String text) => Row(children: [
          Icon(icon, color: AppColors.pinkDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ]);

    Future<void> manageAddress() async {
      await context.push('/home/address');
      if (mounted) ref.invalidate(addressesProvider);
    }

    /// Kartu satu jenis pembayaran. [keys] kosong = belum tersedia.
    Widget option(IconData icon, String title, String subtitle,
        List<String> keys) {
      final selected = keys.contains(_method);
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Material(
          color: selected ? const Color(0xFFFFE8F1) : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? AppColors.pink : AppColors.lavender,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              ListTile(
                enabled: keys.isNotEmpty,
                leading: Icon(icon, size: 30),
                title: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
                trailing: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.pinkDark : null,
                ),
                onTap: () => setState(() => _method = keys.first),
              ),
              if (selected && keys.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 4, 8),
                  child: Wrap(
                    children: [
                      for (final k in keys)
                        Pill(
                          label: paymentMethods[k]!
                              .$1
                              .replaceFirst('Transfer Bank ', ''),
                          selected: k == _method,
                          onTap: () => setState(() => _method = k),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Metode Pembayaran'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child:
                Image.asset('assets/images/logo_sapulaga.png', height: 32),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: heading(
                        Icons.location_on_outlined, 'Alamat Pengiriman'),
                  ),
                  TextButton(
                      onPressed: manageAddress, child: const Text('Ubah')),
                ]),
                if (selected == null)
                  const Text('Belum ada alamat.')
                else ...[
                  Text('${selected['recipient_name']} (${selected['phone']})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${selected['full_address']}, ${selected['city']} '
                      '${selected['postal_code']}'),
                ],
                if (addresses.length > 1)
                  Wrap(children: [
                    for (final a in addresses)
                      Pill(
                        label: a['city'] as String,
                        selected: a['id'] == selected?['id'],
                        onTap: () =>
                            setState(() => _addressId = a['id'] as String),
                      ),
                  ]),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              children: [
                heading(Icons.receipt_long, 'Ringkasan Pesanan'),
                const SizedBox(height: 6),
                for (final i in items)
                  row('${i.name} (x${i.quantity})', i.price * i.quantity,
                      leading: ProductImage(i.imageUrl)),
                row('Subtotal Produk', subtotal,
                    leading: const Icon(Icons.shopping_bag_outlined)),
                row('Ongkos Kirim (Reguler)', shippingCost,
                    leading: const Icon(Icons.local_shipping_outlined,
                        color: AppColors.pink)),
                const Divider(),
                Row(children: [
                  const Expanded(
                    child: Text('Total Bayar',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.pinkDark)),
                  ),
                  Text(rupiah(subtotal + shippingCost),
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.pinkDark)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 16),
          heading(Icons.credit_card, 'Pilih Metode Pembayaran'),
          option(Icons.account_balance, 'Transfer Bank',
              'BCA, BRI, BNI, atau Mandiri',
              const ['bca', 'bri', 'bni', 'mandiri']),
          option(Icons.qr_code_2, 'QRIS', 'Scan QR untuk pembayaran',
              const ['qris']),
          option(Icons.account_balance_wallet, 'E-Wallet',
              'GoPay, DANA, atau OVO', const ['gopay', 'dana', 'ovo']),
          option(Icons.payments_outlined, 'Bayar di Tempat (COD)',
              'Bayar tunai saat barang diterima', const ['cod']),
          option(Icons.credit_card_off, 'Kartu Debit / Kredit',
              'Belum tersedia (perlu payment gateway)', const []),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
            label:
                selected == null ? 'Isi alamat dulu' : 'Lanjutkan Pembayaran',
            busy: _busy,
            onPressed: () {
              if (selected == null) {
                manageAddress();
              } else if (items.isNotEmpty) {
                _order(selected['id'] as String);
              }
            },
          ),
        ),
      ),
    );
  }
}
