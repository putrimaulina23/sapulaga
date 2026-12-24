import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Hanya untuk tampilan. Nilai yang dipakai dihitung di database.
const shippingCost = 25000;

/// ID unik per checkout, supaya tombol ditekan dua kali tidak membuat dua pesanan
String newRequestId() {
  final random = Random.secure();
  final b = List<int>.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

final addressesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final client = Supabase.instance.client;
  return client
      .from('addresses')
      .select()
      .eq('user_id', client.auth.currentUser!.id)
      .order('created_at');
});
