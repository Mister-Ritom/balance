import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../state/providers.dart';
import '../../state/wallet_controller.dart';
import '../../ui/theme/app_theme.dart';

class ScanProcessingScreen extends ConsumerStatefulWidget {
  const ScanProcessingScreen({super.key, required this.image});
  final XFile image;

  @override
  ConsumerState<ScanProcessingScreen> createState() => _ScanProcessingScreenState();
}

class _ScanProcessingScreenState extends ConsumerState<ScanProcessingScreen> {
  bool _error = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _process();
  }

  Future<void> _process() async {
    try {
      final bytes = await widget.image.readAsBytes();
      final base64 = base64Encode(bytes);

      final result = await ref.read(backendServiceProvider).processReceiptBase64(base64);
      
      final amount = result['amount'];
      final cents = ((amount is num ? amount.toDouble() : double.tryParse('$amount') ?? 0) * 100).round();
      final category = (result['category'] as String?) ?? 'Other';
      final merchant = (result['merchant'] as String?) ?? 'Scan Entry';

      if (cents > 0) {
        await ref.read(walletControllerProvider.notifier).addManualExpense(
          amountCents: cents,
          category: category,
          note: merchant,
        );
      }

      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scanned \$${(cents / 100).toStringAsFixed(2)} at $merchant')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = true;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: AppTheme.background.withValues(alpha: 0.80),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: const SizedBox.shrink(),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 128,
                      height: 128,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFF005FAF).withValues(alpha: 0.10),
                          width: 4,
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.rFull),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF005FAF).withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(AppTheme.rFull),
                              ),
                            ),
                          ),
                          Center(
                            child: Icon(
                              _error ? Symbols.error : Symbols.auto_awesome,
                              color: _error ? Colors.red : const Color(0xFF005FAF),
                              size: 52,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_error)
                      Positioned(
                        bottom: -32,
                        left: -32,
                        right: -32,
                        child: Center(
                          child: SizedBox(
                            width: 192,
                            child: LinearProgressIndicator(
                              backgroundColor: AppTheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(AppTheme.rFull),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 72),
                Text(
                  _error ? 'Processing Failed' : 'Processing with AI',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _error ? (_errorMessage ?? 'Unknown error') : 'Categorizing items...',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF43474E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_error) ...[
                  const SizedBox(height: 28),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
