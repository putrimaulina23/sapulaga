import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get db => Supabase.instance.client;

final adminStatsProvider = FutureProvider.autoDispose((ref) async {
  final counts = await Future.wait([
    db.from('products').count(CountOption.exact),
    db.from('profiles').count(CountOption.exact),
    db.from('orders').count(CountOption.exact),
    db.from('events').count(CountOption.exact),
    db.from('event_registrations').count(CountOption.exact),
  ]);
  final orders = await db
      .from('orders')
      .select('order_number, total, status')
      .order('created_at', ascending: false)
      .limit(5);
  return (counts: counts, orders: orders);
});

final adminProductsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db
      .from('products')
      .select('*, product_variants(*), categories(name)')
      .order('created_at', ascending: false);
});

final adminCategoriesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db.from('categories').select().order('name');
});

final adminEventsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db.from('events').select().order('starts_at');
});

Future<bool> confirmDelete(BuildContext context, String name) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hapus data?'),
      content: Text('$name akan dihapus permanen.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal')),
        TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus')),
      ],
    ),
  );
  return yes == true;
}

void showMessage(ScaffoldMessengerState messenger, String text) {
  messenger.showSnackBar(SnackBar(content: Text(text)));
}

String saveError(Object e) {
  if (e is PostgrestException) {
    if (e.code == '23505') return 'Data yang sama sudah ada';
    if (e.code == '23503') return 'Data masih dipakai, tidak bisa dihapus';
    return e.message;
  }
  return 'Gagal. Periksa internet lalu coba lagi';
}
