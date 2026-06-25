import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../state/wallet_controller.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/dashed_rrect.dart';

class ScanReviewScreen extends ConsumerWidget {
  const ScanReviewScreen({super.key});

  static const Color _primary = Color(0xFF005FAF);
  static const Color _secondaryContainer = Color(0xFFD6E3FF);
  static const Color _secondary = Color(0xFF535F70);
  static const Color _onSecondaryContainer = Color(0xFF0A1D36);
  static const Color _outlineVariant = Color(0xFFC2C7CF);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 200),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const SizedBox(height: 24),
                              _TitleRow(onBack: () => Navigator.of(context).maybePop()),
                              const SizedBox(height: 24),
                              _BentoGrid(),
                              const SizedBox(height: 24),
                              _Save(
                                primary: _primary,
                                onSave: () async {
                                  await ref.read(walletControllerProvider.notifier).addManualExpense(
                                        amountCents: 4520,
                                        category: 'Shopping',
                                        note: 'Scanned receipt',
                                      );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Receipt saved locally and synced')),
                                  );
                                  Navigator.of(context).maybePop();
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const _BottomShell(),
        ],
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onBack,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppTheme.rFull),
            ),
            alignment: Alignment.center,
            child: const Icon(Symbols.arrow_back, size: 20),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          'Review Scan',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 24,
                letterSpacing: -0.2,
              ),
        ),
      ],
    );
  }
}

class _BentoGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget card({required Widget child, Color? color, EdgeInsets padding = const EdgeInsets.all(24)}) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? AppTheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: child,
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final isNarrow = c.maxWidth < 420;
        final gap = 16.0;

        final receiptThumb = card(
          padding: const EdgeInsets.all(8),
          child: Container(
            height: 176,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFFEDEEEF), Color(0xFFE1E3E4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        );

        final totalAmount = card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Amount'.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      fontSize: 10,
                      color: const Color(0xFF43474E),
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                r'$45.20',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 32,
                    ),
              ),
            ],
          ),
        );

        final date = card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Date'.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      fontSize: 10,
                      color: const Color(0xFF43474E),
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Nov 12, 2023',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
              ),
            ],
          ),
        );

        final suggested = Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: ScanReviewScreen._secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ScanReviewScreen._secondary,
                  borderRadius: BorderRadius.circular(AppTheme.rFull),
                ),
                alignment: Alignment.center,
                child: const Icon(Symbols.shopping_cart, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Suggested Category'.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            fontSize: 10,
                            color: ScanReviewScreen._onSecondaryContainer,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Shopping',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                            color: ScanReviewScreen._onSecondaryContainer,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.50),
                  borderRadius: BorderRadius.circular(AppTheme.rFull),
                ),
                alignment: Alignment.center,
                child: const Icon(Symbols.edit, size: 18),
              ),
            ],
          ),
        );

        final itemized = card(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Itemized List',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppTheme.rFull),
                    ),
                    child: Text(
                      '2 ITEMS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ItemRow(icon: Symbols.grocery, name: 'Milk', price: r'$3.00'),
              const SizedBox(height: 16),
              _ItemRow(icon: Symbols.egg, name: 'Eggs', price: r'$4.00'),
              const SizedBox(height: 16),
              DashedRRect(
                color: ScanReviewScreen._outlineVariant,
                strokeWidth: 2,
                dash: 8,
                gap: 6,
                radius: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Symbols.add, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Add Item',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF43474E),
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

        if (isNarrow) {
          return Column(
            children: [
              receiptThumb,
              const SizedBox(height: 16),
              totalAmount,
              const SizedBox(height: 16),
              date,
              const SizedBox(height: 16),
              suggested,
              const SizedBox(height: 16),
              itemized,
            ],
          );
        }

        return Column(
          children: [
            receiptThumb,
            SizedBox(height: gap),
            Row(
              children: [
                Expanded(child: totalAmount),
                SizedBox(width: gap),
                Expanded(child: date),
              ],
            ),
            SizedBox(height: gap),
            suggested,
            SizedBox(height: gap),
            itemized,
          ],
        );
      },
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.icon, required this.name, required this.price});
  final IconData icon;
  final String name;
  final String price;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF43474E)),
              const SizedBox(width: 12),
              Text(
                name,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          Text(
            price,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _Save extends StatelessWidget {
  const _Save({required this.primary, required this.onSave});
  final Color primary;
  final Future<void> Function() onSave;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSave,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.20),
              blurRadius: 20,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          'Save Transaction',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
        ),
      ),
    );
  }
}

class _BottomShell extends StatelessWidget {
  const _BottomShell();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppTheme.rXl),
            topRight: Radius.circular(AppTheme.rXl),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
              color: Colors.white.withValues(alpha: 0.80),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: const [
                  _ShellItem(icon: Symbols.add, label: 'Add'),
                  _ShellCenterSelected(icon: Symbols.search, label: 'Search'),
                  _ShellItem(icon: Symbols.mic, label: 'Voice'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellItem extends StatelessWidget {
  const _ShellItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.grey, size: 22),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1.6,
                  color: Colors.grey,
                ),
          ),
        ],
      ),
    );
  }
}

class _ShellCenterSelected extends StatelessWidget {
  const _ShellCenterSelected({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -28),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFF005FAF),
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF005FAF).withValues(alpha: 0.20),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, fill: 1, color: Colors.white),
            const SizedBox(height: 4),
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

