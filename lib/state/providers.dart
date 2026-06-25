import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "../data/repositories/wallet_repository.dart";
import "../data/services/local_db_service.dart";
import "../data/services/backend_service.dart";

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

final isGuestProvider = StateProvider<bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getBool('is_guest_mode') ?? false;
});

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final backendServiceProvider = Provider<BackendService>((ref) {
  return BackendService(ref.watch(supabaseClientProvider));
});

final localDbServiceProvider = Provider<LocalDbService>((ref) {
  return LocalDbService();
});

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(
    localDb: ref.watch(localDbServiceProvider),
    backend: ref.watch(backendServiceProvider),
  );
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
});

