import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const statusLabels = {
  'menunggu_pembayaran': 'Menunggu pembayaran',
  'menunggu_verifikasi': 'Menunggu verifikasi',
  'diproses': 'Diproses',
  'dikirim': 'Dikirim',
  'selesai': 'Selesai',
  'dibatalkan': 'Dibatalkan',
  'pembayaran_ditolak': 'Pembayaran ditolak',
};

const _columns =
    '*, order_items(*, product_variants(products(image_url))), payments(*)';

final ordersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final client = Supabase.instance.client;
  return client
      .from('orders')
      .select(_columns)
      .eq('user_id', client.auth.currentUser!.id)
      .order('created_at', ascending: false);
});

final orderProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
  return Supabase.instance.client
      .from('orders')
      .select(_columns)
      .eq('id', id)
      .single();
});

Map<String, dynamic>? paymentOf(Map<String, dynamic> order) {
  final value = order['payments'];
  if (value is List) return value.firstOrNull as Map<String, dynamic>?;
  return value as Map<String, dynamic>?;
}
