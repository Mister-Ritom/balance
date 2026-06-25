import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/services/gemma_service.dart';
import '../core/config/secrets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// State
// ─────────────────────────────────────────────────────────────────────────────

/// Tracks the lifecycle of the on-device Gemma model.
class GemmaServiceState {
  const GemmaServiceState({
    this.isInitializing = false,
    this.isReady = false,
    this.isDownloaded = false,
    this.selectedModel = Gemma4Model.e2b,
    this.error,
  });

  /// True while downloading or loading the model into memory.
  final bool isInitializing;

  /// True when the model is loaded and ready to generate text.
  final bool isReady;

  /// True when the model is available locally.
  final bool isDownloaded;

  /// Which model variant is active.
  final Gemma4Model selectedModel;

  /// Non-null if initialization failed.
  final String? error;

  GemmaServiceState copyWith({
    bool? isInitializing,
    bool? isReady,
    bool? isDownloaded,
    Gemma4Model? selectedModel,
    String? error,
  }) => GemmaServiceState(
    isInitializing: isInitializing ?? this.isInitializing,
    isReady: isReady ?? this.isReady,
    isDownloaded: isDownloaded ?? this.isDownloaded,
    selectedModel: selectedModel ?? this.selectedModel,
    error: error,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────────────────────────────────────────

class GemmaServiceNotifier extends StateNotifier<GemmaServiceState> {
  GemmaServiceNotifier() : super(const GemmaServiceState()) {
    refreshAvailability();
  }

  final _service = GemmaService();

  GemmaService get service => _service;

  /// Update the [isDownloaded] flag based on disk state.
  Future<void> refreshAvailability() async {
    final downloaded = await _service.isModelInstalled(
      state.selectedModel.modelId,
    );
    state = state.copyWith(isDownloaded: downloaded);
  }

  /// Start downloading + loading the model.
  ///
  /// Safe to call multiple times — if already ready, does nothing.
  Future<void> initialize({Gemma4Model model = Gemma4Model.e2b}) async {
    if (state.isReady || state.isInitializing) return;

    state = state.copyWith(isInitializing: true, selectedModel: model);

    try {
      await _service.initialize(
        model: model,
        huggingFaceToken: Secrets.huggingFaceToken,
      );

      state = state.copyWith(
        isInitializing: false,
        isReady: true,
        isDownloaded: true,
      );
    } catch (e) {
      debugPrint('Gemma init error: $e');
      state = state.copyWith(
        isInitializing: false,
        isReady: false,
        error: e.toString(),
      );
    }
  }

  /// Switch to a different model (resets ready state and re-downloads if needed).
  Future<void> switchModel(Gemma4Model model) async {
    if (model == state.selectedModel && state.isReady) return;
    await _service.dispose();
    state = const GemmaServiceState();
    await initialize(model: model);
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Providers
// ─────────────────────────────────────────────────────────────────────────────

/// Main provider — exposes [GemmaServiceState] and [GemmaServiceNotifier].
final gemmaServiceProvider =
    StateNotifierProvider<GemmaServiceNotifier, GemmaServiceState>(
      (ref) => GemmaServiceNotifier(),
    );

/// Exposes the live download progress of the Gemma model.
///
/// Refactored to a standalone provider to optimize UI rebuilds.
final gemmaDownloadProgressProvider = StreamProvider<double>((ref) {
  final service = ref.watch(gemmaServiceProvider.notifier).service;
  return service.progressStream;
});

// ─────────────────────────────────────────────────────────────────────────────
// Convenience: one-shot generate
// ─────────────────────────────────────────────────────────────────────────────

/// Call parameters for a single inference request.
class GemmaGenerateParams {
  const GemmaGenerateParams({
    required this.systemPrompt,
    required this.userPrompt,
  });

  final String systemPrompt;
  final String userPrompt;

  @override
  bool operator ==(Object other) =>
      other is GemmaGenerateParams &&
      other.systemPrompt == systemPrompt &&
      other.userPrompt == userPrompt;

  @override
  int get hashCode => Object.hash(systemPrompt, userPrompt);
}

/// One-shot text generation provider.
final gemmaGenerateProvider =
    FutureProvider.family<String, GemmaGenerateParams>((ref, params) async {
      final notifier = ref.read(gemmaServiceProvider.notifier);
      if (!notifier.service.isReady) {
        await notifier.initialize();
      }
      return notifier.service.generate(
        systemPrompt: params.systemPrompt,
        userPrompt: params.userPrompt,
      );
    });
