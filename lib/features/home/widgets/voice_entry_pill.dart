import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../ui/theme/app_theme.dart';

class VoiceEntryPill extends StatelessWidget {
  const VoiceEntryPill({
    super.key,
    required this.words,
    required this.isReviewing,
    required this.isProcessing,
    required this.progress,
    required this.onCancel,
    required this.onConfirm,
    required this.onManualFinish,
  });

  final String words;
  final bool isReviewing;
  final bool isProcessing;
  final double progress;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final VoidCallback onManualFinish;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 120, // Clear bottom bar
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.rFull),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.60),
                    borderRadius: BorderRadius.circular(AppTheme.rXl),
                    border: Border.all(
                      color: AppTheme.onBackground.withValues(alpha: 0.08),
                    ),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: isProcessing
                        ? VoiceProcessingView(progress: progress)
                        : Row(
                            key: ValueKey(isReviewing),
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              isReviewing
                                  ? Icon(Symbols.keyboard,
                                      size: 20,
                                      color: AppTheme.onSurfaceVariant
                                          .withValues(alpha: 0.6))
                                  : VoicePulseMic(onTap: onManualFinish),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  isReviewing
                                      ? (words.isEmpty ? '...' : words)
                                      : (words.isEmpty
                                          ? 'Listening...'
                                          : words),
                                  maxLines: 3,
                                  overflow: TextOverflow.visible,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppTheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                        height: 1.4,
                                      ),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 400),
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                        scale: animation, child: child),
                                child: isReviewing
                                    ? Row(
                                        key: const ValueKey('review_buttons'),
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const SizedBox(width: 8),
                                          VoiceActionButton(
                                            icon: Symbols.close,
                                            color: Colors.red
                                                .withValues(alpha: 0.1),
                                            iconColor: Colors.red,
                                            onTap: onCancel,
                                          ),
                                          const SizedBox(width: 8),
                                          VoiceActionButton(
                                            icon: Symbols.arrow_forward,
                                            color: AppTheme.primary,
                                            iconColor: Colors.white,
                                            onTap: onConfirm,
                                          ),
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VoiceProcessingView extends StatelessWidget {
  const VoiceProcessingView({super.key, required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppTheme.primary),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              progress >= 1.0 ? 'SUCCESS!' : 'ADDING TO BUDGET...',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: progress >= 1.0 ? Colors.green : AppTheme.primary,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation(
                progress >= 1.0 ? Colors.green : AppTheme.primary),
          ),
        ),
      ],
    );
  }
}

class VoiceActionButton extends StatelessWidget {
  const VoiceActionButton({
    super.key,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppTheme.rFull),
        ),
        child: Icon(icon, size: 20, color: iconColor),
      ),
    );
  }
}

class VoicePulseMic extends StatefulWidget {
  const VoicePulseMic({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  State<VoicePulseMic> createState() => _VoicePulseMicState();
}

class _VoicePulseMicState extends State<VoicePulseMic>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.2).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
        ),
        child: Icon(
          Symbols.mic,
          size: 20,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}
