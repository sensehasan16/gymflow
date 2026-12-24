import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env_config.dart';

/// Menyediakan instance [SupabaseClient] jika sudah dikonfigurasi.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!EnvConfig.isConfigured) {
    return null;
  }
  return Supabase.instance.client;
});

/// Memantau perubahan status autentikasi admin Supabase.
final authStateChangesProvider = StreamProvider<AuthState?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return Stream.value(null);
  }
  return client.auth.onAuthStateChange;
});
