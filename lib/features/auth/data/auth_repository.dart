import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const resetRedirect = 'com.sapulaga.sapulaga://reset';

final authRepositoryProvider = Provider(
  (ref) => AuthRepository(Supabase.instance.client),
);

class AuthRepository {
  AuthRepository(this.client);

  final SupabaseClient client;

  Future<void> signIn(String email, String password) {
    return client.auth.signInWithPassword(email: email, password: password);
  }

  /// true = langsung masuk, false = harus konfirmasi email dulu
  Future<bool> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final result = await client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': name, 'phone': phone},
    );
    return result.session != null;
  }

  Future<void> sendReset(String email) {
    return client.auth.resetPasswordForEmail(email, redirectTo: resetRedirect);
  }

  Future<void> updatePassword(String password) {
    return client.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> signOut() => client.auth.signOut();
}

String errorMessage(Object error) {
  final text = error.toString().toLowerCase();
  if (text.contains('invalid login')) return 'Email atau kata sandi salah';
  if (text.contains('already registered')) return 'Email sudah terdaftar';
  if (text.contains('not confirmed')) return 'Email belum dikonfirmasi';
  if (text.contains('rate limit')) return 'Terlalu sering. Coba lagi nanti';
  if (text.contains('socket') || text.contains('failed host')) {
    return 'Tidak ada koneksi internet';
  }
  return 'Terjadi kesalahan. Coba lagi';
}
