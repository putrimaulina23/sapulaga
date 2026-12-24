import 'package:flutter/material.dart';

/// Gambar dari Supabase Storage (http) atau dari folder assets.
class ProductImage extends StatelessWidget {
  const ProductImage(this.path, {super.key});

  final String? path;

  @override
  Widget build(BuildContext context) {
    const empty = Center(child: Icon(Icons.image_outlined));
    final source = path;
    if (source == null) return empty;
    if (source.startsWith('http')) {
      return Image.network(source,
          fit: BoxFit.contain, errorBuilder: (_, _, _) => empty);
    }
    return Image.asset(source,
        fit: BoxFit.contain, errorBuilder: (_, _, _) => empty);
  }
}
