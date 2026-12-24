class Variant {
  Variant(Map<String, dynamic> m)
      : id = m['id'] as String,
        size = m['size'] as String,
        color = m['color'] as String,
        stock = m['stock'] as int;

  final String id;
  final String size;
  final String color;
  final int stock;

  String get label => [size, color].where((e) => e.isNotEmpty).join(', ');
}

class Product {
  Product(Map<String, dynamic> m)
      : id = m['id'] as String,
        categoryId = m['category_id'] as String?,
        name = m['name'] as String,
        description = m['description'] as String,
        price = m['price'] as num,
        imageUrl = m['image_url'] as String?,
        variants = [
          for (final v in m['product_variants'] as List)
            Variant(v as Map<String, dynamic>),
        ];

  final String id;
  final String? categoryId;
  final String name;
  final String description;
  final num price;
  final String? imageUrl;
  final List<Variant> variants;

  int get stock => variants.fold(0, (total, v) => total + v.stock);
}
