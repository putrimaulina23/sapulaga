import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pilih foto dari galeri lalu unggah ke folder milik pengguna.
/// Hasilnya path file, atau null jika batal memilih.
Future<String?> pickAndUpload(String bucket, String prefix) async {
  final file = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
  if (file == null) return null;
  final lower = file.name.toLowerCase();
  final ext = lower.endsWith('.png')
      ? 'png'
      : lower.endsWith('.webp')
          ? 'webp'
          : 'jpg';
  final client = Supabase.instance.client;
  final path = '${client.auth.currentUser!.id}/$prefix-'
      '${DateTime.now().millisecondsSinceEpoch}.$ext';
  await client.storage.from(bucket).uploadBinary(
        path,
        await file.readAsBytes(),
        fileOptions:
            FileOptions(contentType: 'image/${ext == 'jpg' ? 'jpeg' : ext}'),
      );
  return path;
}

String friendlyError(Object e) => e is PostgrestException
    ? e.message
    : 'Gagal. Periksa internet lalu coba lagi';
