import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final authControllerProvider = Provider<AuthController>((ref) {
  final controller = AuthController(Supabase.instance.client);
  ref.onDispose(controller.dispose);
  return controller;
});

/// Menyimpan status login dan role. Router mendengarkan perubahan di sini.
class AuthController extends ChangeNotifier {
  AuthController(this._client) {
    _subscription = _client.auth.onAuthStateChange.listen(
      _onChange,
      onError: (Object _) {},
    );
  }

  final SupabaseClient _client;
  late final StreamSubscription<AuthState> _subscription;

  bool loading = true;
  bool recovering = false;
  String? role;
  String? _userId;

  bool get loggedIn => _client.auth.currentSession != null;

  void _onChange(AuthState state) {
    if (state.event == AuthChangeEvent.passwordRecovery) recovering = true;
    final id = state.session?.user.id;
    if (id == null) {
      _userId = null;
      role = null;
      recovering = false;
      loading = false;
      notifyListeners();
    } else if (id != _userId || role == null) {
      _userId = id;
      loadRole();
    } else {
      notifyListeners();
    }
  }

  Future<void> loadRole() async {
    final id = _userId;
    if (id == null) return;
    loading = true;
    role = null;
    notifyListeners();
    String? result;
    try {
      final row = await _client
          .from('profiles')
          .select('role')
          .eq('id', id)
          .single();
      result = row['role'] as String;
    } catch (_) {
      result = null;
    }
    if (id != _userId) return;
    role = result;
    loading = false;
    notifyListeners();
  }

  void finishRecovery() {
    recovering = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
