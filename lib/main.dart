import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
  );

  // Jika "Ingat Saya" tidak dicentang, keluar saat aplikasi dibuka lagi
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('remember') == false) {
    await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
  }

  runApp(const ProviderScope(child: SapulagaApp()));
}
