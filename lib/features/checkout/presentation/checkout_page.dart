import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/primary_button.dart';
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

    Widget row(String label, num value, {bool bold = false}) {
      final style = bold
          ? const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.pinkDark,
            )
          : null;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: style)),
          Text(rupiah(value), style: style),
        ]),
      );
    }

    Widget heading(String text) => Text(text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800));

    Future<void> manageAddress() async {
      await context.push('/home/address');
      if (mounted) ref.invalidate(addressesProvider);
    }

    Future<void> pickMethod() async {
      final chosen = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final m in paymentMethods.entries)
                ListTile(
                  title: Text(m.value.$1),
                  trailing: m.key == _method ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(context, m.key),
                ),
            ],
          ),
        ),
      );
      if (chosen != null && mounted) setState(() => _method = chosen);
    }

    return Scaffold(
      appBar:
          AppBar(centerTitle: true, title: const Text('Checkout Pesanan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        color: AppColors.pinkDark),
                    const SizedBox(width: 6),
                    Expanded(child: heading('Alamat Pengiriman')),
                    TextButton(
                        onPressed: manageAddress, child: const Text('Ubah')),
                  ],
                ),
                if (selected == null)
                  const Text('Belum ada alamat.')
                else ...[
                  Text(
                      '${selected['recipient_name']} (${selected['phone']})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${selected['full_address']}, ${selected['city']} '
                      '${selected['postal_code']}'),
                ],
                if (addresses.length > 1)
                  Wrap(
                    children: [
                      for (final a in addresses)
                        Pill(
                          label: a['city'] as String,
                          selected: a['id'] == selected?['id'],
                          onTap: () => setState(
                              () => _addressId = a['id'] as String),
                        ),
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
                heading('Ringkasan Pesanan'),
                const SizedBox(height: 8),
                for (final i in items)
                  row('${i.name} (x${i.quantity})', i.price * i.quantity),
                const Divider(),
                row('Subtotal Produk', subtotal),
                row('Ongkos Kirim (Reguler)', shippingCost),
                const Divider(),
                row('Total Bayar', subtotal + shippingCost, bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('Metode Pembayaran'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: pickMethod,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    side: const BorderSide(
                        color: AppColors.pinkDark, width: 2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.account_balance_outlined),
                    const SizedBox(width: 10),
                    Expanded(child: Text(paymentMethods[_method]!.$1)),
                    const Icon(Icons.chevron_right),
                  ]),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
            label: selected == null ? 'Isi alamat dulu' : 'Konfirmasi Pesanan',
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
