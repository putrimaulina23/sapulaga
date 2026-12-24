import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/proof_upload.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/product_image.dart';
import '../../../../core/widgets/ui.dart';
import '../../shared/admin_data.dart';

class _VariantInput {
  _VariantInput([Map<String, dynamic>? v])
      : id = v?['id'] as String?,
        size = TextEditingController(text: v?['size'] as String?),
        color = TextEditingController(text: v?['color'] as String?),
        stock = TextEditingController(text: '${v?['stock'] ?? 0}');

  final String? id;
  final TextEditingController size;
  final TextEditingController color;
  final TextEditingController stock;

  Map<String, dynamic> values(String productId) => {
        'product_id': productId,
        'size': size.text.trim(),
        'color': color.text.trim(),
        'stock': int.parse(stock.text.trim()),
      };

  void dispose() {
    size.dispose();
    color.dispose();
    stock.dispose();
  }
}

class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({super.key, this.product});

  final Map<String, dynamic>? product;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.product;
  late String? _id = _old?['id'] as String?;
  late final _name = TextEditingController(text: _old?['name'] as String?);
  late final _price = TextEditingController(
      text: (_old?['price'] as num?)?.round().toString());
  late final _description =
      TextEditingController(text: _old?['description'] as String?);
  late String? _category = _old?['category_id'] as String?;
  late String? _image = _old?['image_url'] as String?;
  late bool _active = _old?['is_active'] as bool? ?? true;
  late final List<_VariantInput> _variants = [
    for (final v in (_old?['product_variants'] as List?) ?? [])
      _VariantInput(v as Map<String, dynamic>),
  ];
  final _removed = <String>[];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_variants.isEmpty) _variants.add(_VariantInput());
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> _upload() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final path = await pickAndUpload('product-images', 'produk');
      if (path != null) {
        _image = db.storage.from('product-images').getPublicUrl(path);
      }
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!_formKey.currentState!.validate()) return;
    final keys = {
      for (final v in _variants)
        '${v.size.text.trim()}|${v.color.text.trim()}',
    };
    if (keys.length != _variants.length) {
      showMessage(messenger, 'Ada varian dengan ukuran dan warna yang sama');
      return;
    }
    setState(() => _busy = true);
    final isNew = _id == null;
    try {
      final data = {
        'name': _name.text.trim(),
        'price': int.parse(_price.text.trim()),
        'description': _description.text.trim(),
        'category_id': _category,
        'image_url': _image,
        'is_active': _active,
      };
      if (isNew) {
        final row =
            await db.from('products').insert(data).select('id').single();
        _id = row['id'] as String;
      } else {
        await db.from('products').update(data).eq('id', _id!);
      }
      for (final id in _removed) {
        await db.from('product_variants').delete().eq('id', id);
      }
      final added = <Map<String, dynamic>>[];
      for (final v in _variants) {
        if (v.id == null) {
          added.add(v.values(_id!));
        } else {
          await db
              .from('product_variants')
              .update(v.values(_id!))
              .eq('id', v.id!);
        }
      }
      if (added.isNotEmpty) await db.from('product_variants').insert(added);
      showMessage(messenger, 'Produk tersimpan');
      navigator.pop();
    } catch (e) {
      // produk baru yang gagal disimpan variannya dibatalkan
      if (isNew && _id != null) {
        try {
          await db.from('products').delete().eq('id', _id!);
          _id = null;
        } catch (_) {}
      }
      showMessage(messenger, saveError(e));
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _number(String? v) =>
      (int.tryParse(v?.trim() ?? '') ?? -1) < 0 ? 'Isi angka 0 atau lebih' : null;

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(adminCategoriesProvider).value ?? [];
    final hasCategory = categories.any((c) => c['id'] == _category);
    return Scaffold(
      appBar: AppBar(
          title: Text(_old == null ? 'Tambah Produk' : 'Edit Produk')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 160, child: ProductImage(_image)),
              OutlinedButton.icon(
                onPressed: _busy ? null : _upload,
                icon: const Icon(Icons.upload),
                label: const Text('Unggah Gambar'),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Nama Produk',
                hint: 'Nama produk',
                controller: _name,
                validator: (v) =>
                    (v?.trim().length ?? 0) < 3 ? 'Minimal 3 huruf' : null,
              ),
              AppTextField(
                label: 'Harga (Rupiah)',
                hint: '150000',
                controller: _price,
                validator: _number,
                keyboardType: TextInputType.number,
              ),
              AppTextField(
                label: 'Deskripsi',
                hint: 'Deskripsi produk',
                controller: _description,
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
              ),
              DropdownButton<String>(
                value: hasCategory ? _category : null,
                isExpanded: true,
                hint: const Text('Pilih kategori'),
                items: [
                  for (final c in categories)
                    DropdownMenuItem(
                      value: c['id'] as String,
                      child: Text(c['name'] as String),
                    ),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan di toko'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              const Text('Varian dan Stok'),
              for (final v in _variants)
                Padding(
                  key: ObjectKey(v),
                  padding: const EdgeInsets.only(top: 8),
                  child: Panel(
                    child: Column(children: [
                      AppTextField(
                        label: 'Ukuran (boleh kosong)',
                        hint: 'M / 40',
                        controller: v.size,
                        validator: (_) => null,
                      ),
                      AppTextField(
                        label: 'Warna (boleh kosong)',
                        hint: 'Navy Pink',
                        controller: v.color,
                        validator: (_) => null,
                      ),
                      AppTextField(
                        label: 'Stok',
                        hint: '10',
                        controller: v.stock,
                        validator: _number,
                        keyboardType: TextInputType.number,
                      ),
                      if (_variants.length > 1)
                        TextButton(
                          onPressed: () => setState(() {
                            if (v.id != null) _removed.add(v.id!);
                            _variants.remove(v);
                          }),
                          child: const Text('Hapus varian'),
                        ),
                    ]),
                  ),
                ),
              TextButton.icon(
                onPressed: () =>
                    setState(() => _variants.add(_VariantInput())),
                icon: const Icon(Icons.add),
                label: const Text('Tambah varian'),
              ),
              PrimaryButton(label: 'Simpan', busy: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
