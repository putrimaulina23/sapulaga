import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/product.dart';

final productsProvider = FutureProvider.autoDispose<List<Product>>((ref) async {
  final rows = await Supabase.instance.client
      .from('products')
      .select('*, product_variants(*)')
      .eq('is_active', true)
      .order('created_at', ascending: false);
  return [for (final row in rows) Product(row)];
});

final categoriesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return Supabase.instance.client
      .from('categories')
      .select('id, name')
      .order('name');
});
