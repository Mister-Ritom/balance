import 'package:flutter/material.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/secrets.dart';
import 'core/config/supabase_config.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'state/providers.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  // Initialize FlutterGemma with the HuggingFace token for gated models (Gemma 4).
  FlutterGemma.initialize(
    huggingFaceToken: Secrets.huggingFaceToken,
  );

  // Gemma model is lazy-loaded on first use via GemmaServiceNotifier.

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final isGuest = ref.watch(isGuestProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
    final hasSession = Supabase.instance.client.auth.currentSession != null;

    return MaterialApp(
      title: 'Balance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: authState.when(
        data: (_) {
          if (hasSession || isGuest) {
            return const HomeScreen();
          }
          if (!hasSeenOnboarding) {
            return const OnboardingScreen();
          }
          return const SignInScreen();
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => const SignInScreen(),
      ),
    );
  }
}
