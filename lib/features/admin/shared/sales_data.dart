import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'admin_data.dart';

typedef Sale = ({DateTime date, num amount, String label});

/// Penjualan = pembayaran yang diterima, ditambah pesanan COD yang selesai.
final salesProvider = FutureProvider.autoDispose<List<Sale>>((ref) async {
  final payments = await db
      .from('payments')
      .select('amount, verified_at, orders(order_number, status), '
          'event_registrations(participant_name)')
      .eq('status', 'diterima');
  final cod = await db
      .from('orders')
      .select('order_number, total, updated_at')
      .eq('payment_method', 'cod')
      .eq('status', 'selesai');
  DateTime date(Object? v) => DateTime.parse(v as String).toLocal();
  return <Sale>[
    for (final p in payments)
      if (p['orders']?['status'] != 'dibatalkan')
        (
          date: date(p['verified_at']),
          amount: p['amount'] as num,
          label: p['orders'] != null
              ? p['orders']['order_number'] as String
              : 'Event: ${p['event_registrations']?['participant_name']}',
        ),
    for (final o in cod)
      (
        date: date(o['updated_at']),
        amount: o['total'] as num,
        label: '${o['order_number']} (COD)',
      ),
  ]..sort((a, b) => b.date.compareTo(a.date));
});
