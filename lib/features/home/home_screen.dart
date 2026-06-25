import 'dart:async';
import 'dart:ui';

import 'package:balance/features/home/widgets/gemma_management_sheet.dart';
import 'package:balance/state/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../state/gemma_providers.dart';
import '../../state/wallet_controller.dart';
import '../scan/scan_viewfinder_screen.dart';
import '../transactions/add_manual/manual_entry_screen.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/bento_card.dart';
import '../../ui/widgets/dashed_rrect.dart';
import 'widgets/voice_entry_pill.dart';
import 'models.dart';

enum HomeRange { daily, monthly, yearly }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  HomeRange _range = HomeRange.daily;
  bool _isListening = false;
  bool _isReviewing = false;
  bool _isProcessing = false;
  double _voiceProgress = 0.0;
  final SpeechToText _speech = SpeechToText();
  String _wordsSpoken = '';
  late AnimationController _progressController;
  Timer? _silenceTimer;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _progressController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 400),
        )..addListener(() {
          setState(() => _voiceProgress = _progressController.value);
        });
  }

  @override
  void dispose() {
    _progressController.dispose();
    _silenceTimer?.cancel();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    await _speech.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _quickVoiceParse() async {
    if (!_speech.isAvailable) {
      await _initSpeech();
    }

    if (!_speech.isAvailable && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Speech recognition not available')),
      );
      return;
    }

    // Hard Reset: Cancel any existing session to flush 'ghost text'
    await _speech.cancel();
    _silenceTimer?.cancel();

    if (_isListening) {
      // Manual Finish: Tap again to review
      _speech.stop();
      setState(() {
        _isListening = false;
        _isReviewing = true;
      });
      return;
    }

    setState(() {
      _isListening = true;
      _isReviewing = false;
      _isProcessing = false;
      _wordsSpoken = '';
      _voiceProgress = 0.0;
    });

    await _speech.listen(
      onResult: (result) {
        // Reset silence timer every time we hear a new result
        _silenceTimer?.cancel();
        _silenceTimer = Timer(const Duration(milliseconds: 1500), () {
          if (_isListening) {
            _speech.stop();
            setState(() {
              _isListening = false;
              _isReviewing = true;
            });
          }
        });

        setState(() {
          _wordsSpoken = result.recognizedWords;
        });
        if (result.finalResult) {
          _silenceTimer?.cancel();
          _speech.stop();
          setState(() {
            _isListening = false;
            _isReviewing = true;
          });
        }
      },
    );
  }

  void _cancelVoice() {
    _speech.stop();
    _silenceTimer?.cancel();
    setState(() {
      _isListening = false;
      _isReviewing = false;
      _isProcessing = false;
      _wordsSpoken = '';
      _voiceProgress = 0.0;
    });
  }

  Future<void> _confirmVoice() async {
    setState(() {
      _isReviewing = false;
      _isProcessing = true;
    });

    // Optimistic Shoot 0 -> 0.85
    _progressController.value = 0.0;
    await _progressController.animateTo(0.85, curve: Curves.easeOutCubic);

    await _processTranscription(_wordsSpoken);
  }

  Future<void> _processTranscription(String text) async {
    if (text.isEmpty) {
      _cancelVoice();
      return;
    }

    try {
      final parsed = await ref.read(backendServiceProvider).parseEntry(text);
      final amountRaw = parsed['amount'];
      final amount = amountRaw is num
          ? amountRaw.toDouble()
          : double.tryParse('$amountRaw') ?? 0;
      final cents = (amount * 100).round();
      if (cents > 0) {
        await ref
            .read(walletControllerProvider.notifier)
            .addManualExpense(
              amountCents: cents,
              category: (parsed['category'] as String?) ?? 'Other',
              note: (parsed['merchant'] as String?) ?? text,
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${_formatCents(-cents)} from voice entry'),
        ),
      );

      // Finish Progress
      await _progressController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 200),
      );
      await Future.delayed(const Duration(milliseconds: 300));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Voice parse failed: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isListening = false;
          _isReviewing = false;
          _isProcessing = false;
          _wordsSpoken = '';
          _voiceProgress = 0.0;
        });
        _progressController.value = 0.0;
      }
    }
  }

  Future<void> _handleSyncTap() async {
    // 1. Request SMS Permission
    final granted = await _requestSmsPermission();
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Permission denied. Please enable SMS access in settings.',
          ),
        ),
      );
      return;
    }

    // 2. Trigger Scan (TODO)
    await _scanMessagesAndSync();
  }

  Future<bool> _requestSmsPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<void> _scanMessagesAndSync() async {
    final gemmaState = ref.read(gemmaServiceProvider);

    if (!gemmaState.isDownloaded) {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => const GemmaManagementSheet(),
      );
      return;
    }

    // TODO: Implement actual SMS scanning and AI processing
    // This will involve reading its inbox and sending snippets to backendServiceProvider.parseEntry
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Starting on-device AI scan...'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletAsync = ref.watch(walletControllerProvider);
    final wallet = walletAsync.valueOrNull;

    // Calculate dynamic chart bars
    final bars = <HomeChartBar>[];
    if (wallet != null) {
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month);

      // Group expenses by category for current month
      final categorySpending = <String, int>{};
      for (final tx in wallet.txns) {
        final txDate = DateTime.tryParse(tx.occurredAtIso);
        if (txDate != null &&
            txDate.isAfter(monthStart) &&
            tx.amountCents < 0) {
          categorySpending[tx.category] =
              (categorySpending[tx.category] ?? 0) + tx.amountCents.abs();
        }
      }

      // Top 4 categories or specifically tracked ones
      final displayCategories = [
        'Food',
        'Shopping',
        'Utility',
        'Entertainment',
      ];
      for (final cat in displayCategories) {
        final spent = categorySpending[cat] ?? 0;
        final budget = wallet.budgets.any((b) => b.category == cat)
            ? wallet.budgets.firstWhere((b) => b.category == cat).limitCents
            : 0;

        final double heightFactor = budget > 0
            ? (spent / budget).clamp(0.01, 1.0)
            : (spent > 0 ? 0.5 : 0.01);

        bars.add(
          HomeChartBar(
            icon: _iconForCategory(cat),
            iconBg: _iconBgForCategory(cat),
            iconFg: _iconFgForCategory(cat),
            amountLabel: '\$${(spent / 100).toStringAsFixed(0)}',
            heightFactor: heightFactor,
            barBg: _iconBgForCategory(cat).withValues(alpha: 0.2),
            barFill: _iconFgForCategory(cat).withValues(alpha: 0.6),
            dashedOutline: budget > 0 && spent > budget,
            amountColor: spent > budget ? Colors.red : null,
          ),
        );
      }
    }

    final txns = (wallet?.txns ?? const [])
        .take(8)
        .map(
          (t) => TodayTxn(
            title: t.title,
            subtitle: _subtitle(t.occurredAtIso, t.category),
            amount: _formatCents(t.amountCents),
            icon: _iconForCategory(t.category),
            iconBg: _iconBgForCategory(t.category),
            iconFg: _iconFgForCategory(t.category),
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Balance'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref
                      .read(walletControllerProvider.notifier)
                      .refreshFromCloud(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 200),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const SizedBox(height: 16),
                              _HeroBalance(
                                balanceText: _balanceText(
                                  wallet?.balanceCents ?? 0,
                                ),
                              ),
                              const SizedBox(height: 24),
                              _RangeTabs(
                                value: _range,
                                onChanged: (v) => setState(() => _range = v),
                              ),
                              const SizedBox(height: 24),
                              _SyncPermissionBanner(onTap: _handleSyncTap),
                              const SizedBox(height: 24),
                              _BentoChartGrid(bars: bars),
                              const SizedBox(height: 28),
                              _TodayHeader(),
                              const SizedBox(height: 16),
                              if (walletAsync.isLoading && wallet == null)
                                const Padding(
                                  padding: EdgeInsets.only(top: 24),
                                  child: CircularProgressIndicator(),
                                )
                              else if (txns.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Text(
                                    'No transactions yet',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppTheme.onSurfaceVariant,
                                        ),
                                  ),
                                )
                              else
                                ...txns.map(_TxnCard.new),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          _BottomShell(onVoiceParse: _quickVoiceParse),
          if (_isListening || _isReviewing || _isProcessing) ...[
            // Transparent overlay for 'Tap Outside to Dismiss'
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _cancelVoice,
                child: Container(color: Colors.transparent),
              ),
            ),
            VoiceEntryPill(
              words: _wordsSpoken,
              isReviewing: _isReviewing,
              isProcessing: _isProcessing,
              progress: _voiceProgress,
              onCancel: _cancelVoice,
              onConfirm: _confirmVoice,
              onManualFinish: _quickVoiceParse,
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroBalance extends StatelessWidget {
  const _HeroBalance({required this.balanceText});
  final String balanceText;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFDAD2),
                borderRadius: BorderRadius.circular(AppTheme.rFull),
              ),
              child: Text(
                'Personal'.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  fontSize: 10,
                  color: const Color(0xFF703629),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppTheme.rFull),
              ),
              child: Row(
                children: [
                  Text(
                    'this month'.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      fontSize: 10,
                      color: AppTheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Symbols.expand_more,
                    size: 14,
                    color: AppTheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Opacity(
              opacity: 0.40,
              child: Text(
                r'$',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 32,
                  color: const Color(0xFF8C4D3F),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              balanceText,
              style: GoogleFonts.unbounded(
                fontWeight: FontWeight.w800,
                fontSize: 72,
                height: 1.0,
                letterSpacing: -1.0,
                color: AppTheme.onBackground,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _balanceText(int cents) {
  final amount = cents / 100.0;
  return amount.toStringAsFixed(1);
}

String _formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs() / 100.0;
  return '$sign\$${abs.toStringAsFixed(2)}';
}

String _subtitle(String iso, String category) {
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return category;
  final hh = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final mm = dt.minute.toString().padLeft(2, '0');
  final ap = dt.hour >= 12 ? 'PM' : 'AM';
  return '$hh:$mm $ap • $category';
}

IconData _iconForCategory(String c) {
  final s = c.toLowerCase();
  if (s.contains('food') || s.contains('dining')) return Symbols.lunch_dining;
  if (s.contains('shop')) return Symbols.shopping_bag;
  if (s.contains('entertain')) return Symbols.movie;
  if (s.contains('utility') || s.contains('phone')) return Symbols.phone_iphone;
  return Symbols.receipt_long;
}

Color _iconBgForCategory(String c) {
  final s = c.toLowerCase();
  if (s.contains('food') || s.contains('dining')) {
    return const Color(0xFFFFDAD2);
  }
  if (s.contains('shop')) return const Color(0xFFFFDAD6);
  if (s.contains('entertain') || s.contains('utility')) {
    return const Color(0xFFCBE6FF);
  }
  return AppTheme.surfaceContainerHighest;
}

Color _iconFgForCategory(String c) {
  final s = c.toLowerCase();
  if (s.contains('food') || s.contains('dining')) {
    return const Color(0xFF703629);
  }
  if (s.contains('shop')) return const Color(0xFF930010);
  if (s.contains('entertain') || s.contains('utility')) {
    return const Color(0xFF004B71);
  }
  return AppTheme.onSurfaceVariant;
}

class _RangeTabs extends StatelessWidget {
  const _RangeTabs({required this.value, required this.onChanged});
  final HomeRange value;
  final ValueChanged<HomeRange> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, HomeRange v) {
      final selected = value == v;
      return GestureDetector(
        onTap: () => onChanged(v),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.surfaceContainerHigh
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppTheme.rFull),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: selected ? AppTheme.onBackground : Colors.grey.shade400,
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        tab('Daily', HomeRange.daily),
        const SizedBox(width: 16),
        tab('Monthly', HomeRange.monthly),
        const SizedBox(width: 16),
        tab('Yearly', HomeRange.yearly),
      ],
    );
  }
}

class _SyncPermissionBanner extends StatelessWidget {
  const _SyncPermissionBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      onTap: onTap,
      color: AppTheme.ocean.withValues(alpha: 0.12),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.ocean.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTheme.rFull),
            ),
            child: const Icon(
              Symbols.magic_button,
              color: Color(0xFF004B71),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Automate your tracking',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Grant message access to automatically scan and import transactions from your other apps.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Symbols.chevron_right,
            color: AppTheme.onSurfaceVariant,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _BentoChartGrid extends StatelessWidget {
  const _BentoChartGrid({required this.bars});
  final List<HomeChartBar> bars;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        height: 192,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (int i = 0; i < bars.length; i++) ...[
              Expanded(child: _ChartBar(b: bars[i])),
              if (i != bars.length - 1) const SizedBox(width: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChartBar extends StatelessWidget {
  const _ChartBar({required this.b});
  final HomeChartBar b;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _BarPill(
              heightFactor: b.heightFactor,
              bg: b.barBg,
              fill: b.barFill,
              dashed: b.dashedOutline,
              dashedColor: b.dashedColor,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: b.iconBg,
            borderRadius: BorderRadius.circular(AppTheme.rFull),
          ),
          alignment: Alignment.center,
          child: Icon(b.icon, size: 20, color: b.iconFg),
        ),
        const SizedBox(height: 8),
        Text(
          b.amountLabel,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 10,
            color: b.amountColor ?? AppTheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BarPill extends StatelessWidget {
  const _BarPill({
    required this.heightFactor,
    required this.bg,
    required this.fill,
    required this.dashed,
    required this.dashedColor,
  });

  final double heightFactor;
  final Color bg;
  final Color fill;
  final bool dashed;
  final Color? dashedColor;

  @override
  Widget build(BuildContext context) {
    final pill = ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.rFull),
      child: LayoutBuilder(
        builder: (context, c) {
          final h = c.maxHeight;
          final barHeight = h * heightFactor;
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(color: bg),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: barHeight,
                child: Container(color: fill),
              ),
            ],
          );
        },
      ),
    );

    if (!dashed) return pill;

    return DashedRRect(
      color: dashedColor ?? AppTheme.primary.withValues(alpha: 0.40),
      strokeWidth: 2,
      dash: 6,
      gap: 4,
      radius: AppTheme.rFull,
      child: pill,
    );
  }
}

class _TodayHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          'Today',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: AppTheme.onBackground.withValues(alpha: 0.60),
          ),
        ),
      ),
    );
  }
}

class _TxnCard extends StatelessWidget {
  const _TxnCard(this.t);
  final TodayTxn t;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: BentoCard(
        color: AppTheme.surfaceContainerLowest,
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: t.iconBg,
                      borderRadius: BorderRadius.circular(AppTheme.rFull),
                    ),
                    alignment: Alignment.center,
                    child: Icon(t.icon, color: t.iconFg, size: 22),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 12,
                                color: AppTheme.onSurfaceVariant.withValues(
                                  alpha: 0.60,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              t.amount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomShell extends StatelessWidget {
  const _BottomShell({required this.onVoiceParse});

  final Future<void> Function() onVoiceParse;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 0),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppTheme.rXl),
              topRight: Radius.circular(AppTheme.rXl),
            ),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.fromLTRB(32, 16, 32, 40),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.80),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A191C1D),
                      blurRadius: 32,
                      offset: Offset(0, -8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _BottomItem(
                      icon: Symbols.add,
                      label: 'Add',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ManualEntryScreen(),
                        ),
                      ),
                    ),
                    _BottomItem(
                      icon: Symbols.search,
                      label: 'Scan',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ScanViewfinderScreen(),
                        ),
                      ),
                    ),
                    _VoiceFab(onTap: onVoiceParse),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.bold,
      fontSize: 12,
      letterSpacing: 1.6,
      color: Colors.blueGrey,
    );

    return InkResponse(
      onTap: onTap,
      radius: 36,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.grey, size: 24),
            const SizedBox(height: 4),
            Text(label.toUpperCase(), style: textStyle),
          ],
        ),
      ),
    );
  }
}

class _VoiceFab extends StatelessWidget {
  const _VoiceFab({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33021A54),
              blurRadius: 18,
              offset: Offset(0, 10),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(Symbols.mic, fill: 1, color: Colors.white, size: 30),
      ),
    );
  }
}
