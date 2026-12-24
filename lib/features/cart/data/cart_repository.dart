import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../products/domain/product.dart';

class CartItem {
  CartItem(Map<String, dynamic> m)
      : id = m['id'] as String,
        quantity = m['quantity'] as int,
        variant = Variant(m['product_variants'] as Map<String, dynamic>),
        product = (m['product_variants'] as Map)['products']
            as Map<String, dynamic>;

  final String id;
  final int quantity;
  final Variant variant;
  final Map<String, dynamic> product;

  String get name => product['name'] as String;
  num get price => product['price'] as num;
  String? get imageUrl => product['image_url'] as String?;
}

final cartRepositoryProvider = Provider(
  (ref) => CartRepository(Supabase.instance.client),
);

final cartProvider = FutureProvider.autoDispose<List<CartItem>>(
  (ref) => ref.watch(cartRepositoryProvider).items(),
);

class CartRepository {
  CartRepository(this.client);

  final SupabaseClient client;

  Future<String> _cartId() async {
    final row = await client
        .from('carts')
        .upsert({'user_id': client.auth.currentUser!.id}, onConflict: 'user_id')
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<List<CartItem>> items() async {
    final rows = await client
        .from('cart_items')
        .select('id, quantity, product_variants(*, products(*))')
        .eq('cart_id', await _cartId())
        .order('created_at');
    return [
      for (final row in rows)
        if ((row['product_variants'] as Map?)?['products'] != null)
          CartItem(row),
    ];
  }

  /// Mengembalikan ID item. replace: pakai jumlah ini (untuk Beli Sekarang)
  Future<String> add(Variant variant, int quantity,
      {bool replace = false}) async {
    final cartId = await _cartId();
    final old = await client
        .from('cart_items')
        .select('quantity')
        .eq('cart_id', cartId)
        .eq('variant_id', variant.id)
        .maybeSingle();
    final total =
        quantity + (replace ? 0 : (old?['quantity'] as int?) ?? 0);
    final row = await client.from('cart_items').upsert({
      'cart_id': cartId,
      'variant_id': variant.id,
      'quantity': total > variant.stock ? variant.stock : total,
    }, onConflict: 'cart_id,variant_id').select('id').single();
    return row['id'] as String;
  }

  Future<void> setQuantity(String itemId, int quantity) async {
    await client
        .from('cart_items')
        .update({'quantity': quantity}).eq('id', itemId);
  }

  Future<void> remove(String itemId) async {
    await client.from('cart_items').delete().eq('id', itemId);
  }
}
