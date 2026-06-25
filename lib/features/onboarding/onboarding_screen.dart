import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../../ui/theme/app_theme.dart';
import '../auth/auth_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  Future<void> _onComplete() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool('has_seen_onboarding', true);
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (v) => setState(() => _index = v),
                children: const [
                  _Slide(
                    title: 'Your money, managed by you, with AI intelligence.',
                    subtitle:
                        'Experience a new era of personal finance where technology serves your goals.',
                    hero: _HeroRobotCard(),
                  ),
                  _Slide(
                    title: 'Scan, Categorize, & Go.',
                    subtitle:
                        'Simply snap a photo of any receipt or bill to automatically track expenses.',
                    hero: _HeroScanCard(),
                  ),
                  _Slide(
                    title: 'Set Budgets. Track Progress.',
                    subtitle: 'Instantly see where your money goes with intuitive bento charts.',
                    hero: _HeroBudgetCard(),
                  ),
                  _Slide(
                    title: 'Your data stays on your phone.',
                    subtitle:
                        'AI runs entirely on-device using Gemma 4. Nothing you type or scan ever leaves your phone — no cloud, no servers, no exceptions.',
                    hero: _HeroPrivacyCard(),
                  ),
                ],
              ),
            ),
            Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    4,
                    (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.all(4),
                        width: _index == i ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: _index == i
                                ? AppTheme.primary
                                : AppTheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999))))),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF191C1D),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      padding: const EdgeInsets.symmetric(vertical: 18)),
                  onPressed: () {
                    if (_index == 3) {
                      _onComplete();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(_index == 3 ? 'Get Started' : 'Next',
                      style: const TextStyle(color: Color(0xFFFFB199), fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.title, required this.subtitle, required this.hero});
  final String title;
  final String subtitle;
  final Widget hero;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          hero,
          const SizedBox(height: 28),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _HeroRobotCard extends StatelessWidget {
  const _HeroRobotCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      width: double.infinity,
      decoration: BoxDecoration(color: const Color(0xFFFFDAD2), borderRadius: BorderRadius.circular(24)),
      child: const Center(child: Icon(Icons.smart_toy_rounded, size: 120, color: Color(0xFF8C4D3F))),
    );
  }
}

class _HeroScanCard extends StatelessWidget {
  const _HeroScanCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      width: double.infinity,
      decoration: BoxDecoration(color: const Color(0xFFCBE6FF), borderRadius: BorderRadius.circular(24)),
      child: Center(
        child: Container(
          width: 180,
          height: 220,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.receipt_long_rounded, size: 96, color: Color(0xFF21638D)),
        ),
      ),
    );
  }
}

class _HeroBudgetCard extends StatelessWidget {
  const _HeroBudgetCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFFD6E3FF), borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [0.4, 0.7, 0.95, 0.6, 0.8]
                  .map((v) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FractionallySizedBox(
                            alignment: Alignment.bottomCenter,
                            heightFactor: v,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.7),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(999)),
                              ),
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPrivacyCard extends StatelessWidget {
  const _HeroPrivacyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0F1923),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          // Subtle grid overlay
          Positioned.fill(
            child: CustomPaint(painter: _GridPainter()),
          ),
          // Glow behind shield
          Center(
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF3DDC84).withValues(alpha: 0.25),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Main content
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Shield icon
              Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.shield_rounded, size: 96, color: Color(0xFF3DDC84)),
                  const Positioned(
                    bottom: 22,
                    child: Icon(Icons.lock_rounded, size: 32, color: Color(0xFF0F1923)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Feature chips
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PrivacyChip(label: 'On-Device', icon: Icons.smartphone_rounded),
                  const SizedBox(width: 8),
                  _PrivacyChip(label: 'No Cloud', icon: Icons.cloud_off_rounded),
                  const SizedBox(width: 8),
                  _PrivacyChip(label: 'Gemma 4', icon: Icons.auto_awesome_rounded),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyChip extends StatelessWidget {
  const _PrivacyChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF3DDC84).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF3DDC84).withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF3DDC84)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF3DDC84),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// Draws a faint dot-grid onto the privacy card's dark background
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 24.0;
    final paint = Paint()
      ..color = const Color(0xFF3DDC84).withValues(alpha: 0.06)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.fill;

    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
