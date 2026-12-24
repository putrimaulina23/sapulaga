import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef Profile = ({String name, String phone, String? photo});

final profileProvider = FutureProvider.autoDispose<Profile>((ref) async {
  final client = Supabase.instance.client;
  final row = await client
      .from('profiles')
      .select()
      .eq('id', client.auth.currentUser!.id)
      .single();
  String? photo;
  final path = row['avatar_url'] as String?;
  if (path != null) {
    // bucket privat: pakai tautan sementara (1 jam)
    photo = await client.storage
        .from('profile-images')
        .createSignedUrl(path, 3600);
  }
  return (
    name: row['full_name'] as String,
    phone: (row['phone'] as String?) ?? '',
    photo: photo,
  );
});
