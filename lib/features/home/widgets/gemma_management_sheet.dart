import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../state/gemma_providers.dart';
import '../../../data/services/gemma_service.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../ui/widgets/bento_card.dart';

class GemmaManagementSheet extends ConsumerWidget {
  const GemmaManagementSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gemmaServiceProvider);
    final progress = ref.watch(gemmaDownloadProgressProvider).valueOrNull ?? 0.0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.rXl)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 40,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.rXl)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.rFull),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (state.error != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Text(
                        'Error: ${state.error}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.red.shade900,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (state.isInitializing)
                    _DownloadingView(
                      model: state.selectedModel,
                      progress: progress,
                    )
                  else
                    _InformationView(
                      onSelect: (model) => ref.read(gemmaServiceProvider.notifier).switchModel(model),
                      selectedModel: state.selectedModel,
                      isReady: state.isReady,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InformationView extends StatelessWidget {
  const _InformationView({
    required this.onSelect,
    required this.selectedModel,
    required this.isReady,
  });

  final ValueChanged<Gemma4Model> onSelect;
  final Gemma4Model selectedModel;
  final bool isReady;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.ocean.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.rLg),
              ),
              child: const Icon(Symbols.shield_lock, color: Color(0xFF004B71), size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'On-Device Intelligence',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      letterSpacing: -0.5,
                      color: AppTheme.onBackground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Your data stays on your phone. We use local AI models to process everything privately.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: _ModelOptionCard(
                model: Gemma4Model.e2b,
                isSelected: selectedModel == Gemma4Model.e2b,
                isReady: isReady && selectedModel == Gemma4Model.e2b,
                onTap: () => onSelect(Gemma4Model.e2b),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _ModelOptionCard(
                model: Gemma4Model.e4b,
                isSelected: selectedModel == Gemma4Model.e4b,
                isReady: isReady && selectedModel == Gemma4Model.e4b,
                onTap: () => onSelect(Gemma4Model.e4b),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModelOptionCard extends StatelessWidget {
  const _ModelOptionCard({
    required this.model,
    required this.isSelected,
    required this.isReady,
    required this.onTap,
  });

  final Gemma4Model model;
  final bool isSelected;
  final bool isReady;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      onTap: isReady ? null : onTap,
      color: isSelected ? AppTheme.ocean.withValues(alpha: 0.1) : AppTheme.surfaceContainerLow,
      padding: const EdgeInsets.all(16),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                model == Gemma4Model.e2b ? 'Mobile' : 'Power',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isSelected ? const Color(0xFF004B71) : Colors.grey.shade600,
                      letterSpacing: 1.2,
                    ),
              ),
              if (isReady)
                const Icon(Symbols.check_circle, color: Colors.green, size: 16, fill: 1)
              else if (isSelected)
                const Icon(Symbols.download, color: Color(0xFF004B71), size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            model.displayName.split('(').first.trim(),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '${model.totalSizeGb} GB',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Text(
              isReady ? 'Active' : (isSelected ? 'Download' : 'Select'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: isReady 
                        ? Colors.green.shade700 
                        : (isSelected ? const Color(0xFF004B71) : AppTheme.onSurfaceVariant),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadingView extends StatelessWidget {
  const _DownloadingView({
    required this.model,
    required this.progress,
  });

  final Gemma4Model model;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final currentGb = (progress / 100 * model.totalSizeGb).toStringAsFixed(1);
    final totalGb = model.totalSizeGb.toStringAsFixed(1);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Downloading Intelligence',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppTheme.onBackground,
                    ),
                  ),
                  Text(
                    model.displayName.split('(').first.trim(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
            ),
            Text(
              '${progress.toInt()}%',
              style: GoogleFonts.unbounded(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Stack(
          children: [
            Container(
              height: 12,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppTheme.rFull),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 12,
              width: MediaQuery.of(context).size.width * (progress / 100),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.ocean, AppTheme.primary],
                ),
                borderRadius: BorderRadius.circular(AppTheme.rFull),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.ocean.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Optimizing local experience...',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
            ),
            Text(
              '$currentGb GB / $totalGb GB',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'Courier', // Monospace-ish feel for sizes
                    fontWeight: FontWeight.w800,
                    color: AppTheme.onBackground,
                  ),
            ),
          ],
        ),
      ],
    );
  }
}
