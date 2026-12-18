import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app.dart';
import 'core/backend.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://nbcbuvtrcylmaaqjhibv.supabase.co',
    ),
    anonKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: 'sb_publishable_t8rLPo6LhvDHVeWPx57o5A_K9x5gP3I',
    ),
  );
  Supabase.instance.client.auth.onAuthStateChange.listen(
    (_) => Backend.instance.load(),
  );
  Backend.instance.load();
  runApp(const IdealappApp());
}
