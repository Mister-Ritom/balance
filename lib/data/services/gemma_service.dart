import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'prompt_templates.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Gemma 4 model catalogue
// ─────────────────────────────────────────────────────────────────────────────

/// Phone-compatible Gemma 4 models.
enum Gemma4Model {
  e2b(
    displayName: 'Gemma 4 E2B (2.4 GB)',
    url:
        'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/main/gemma-4-E2B-it-web.task',
    recommendedRamGb: 4,
    totalSizeGb: 2.4,
  ),
  e4b(
    displayName: 'Gemma 4 E4B (4.3 GB)',
    url:
        'https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/main/gemma-4-E4B-it-web.task',
    recommendedRamGb: 8,
    totalSizeGb: 4.3,
  );

  const Gemma4Model({
    required this.displayName,
    required this.url,
    required this.recommendedRamGb,
    required this.totalSizeGb,
  });

  final String displayName;
  final String url;
  final int recommendedRamGb;
  final double totalSizeGb;

  /// Derived filename for installation tracking.
  String get modelId => url.split('/').last;
}

// ─────────────────────────────────────────────────────────────────────────────
// GemmaService
// ─────────────────────────────────────────────────────────────────────────────

/// On-device inference service wrapping flutter_gemma 0.13.2.
class GemmaService {
  InferenceModel? _model;
  bool _isReady = false;

  /// Broadcast controller for model download progress.
  final _progressController = StreamController<double>.broadcast();

  /// Stream of download progress (0.0 to 100.0).
  Stream<double> get progressStream => _progressController.stream;

  bool get isReady => _isReady;

  // ── Availability ──────────────────────────────────────────────────────────

  /// Checks if a specific model file is locally available on disk.
  Future<bool> isModelInstalled(String modelId) async {
    return FlutterGemma.isModelInstalled(modelId);
  }

  // ── Initialization ────────────────────────────────────────────────────────

  /// Downloads (once) and loads the model into memory.
  Future<void> initialize({
    Gemma4Model model = Gemma4Model.e2b,
    String? huggingFaceToken,
    int maxTokens = 1024,
  }) async {
    // Note: Global configuration is already set in main.dart via FlutterGemma.initialize().

    // 1. Install/Download from network
    // withProgress provides an int (0-100)
    await FlutterGemma.installModel(
      modelType: ModelType.gemmaIt,
    ).fromNetwork(model.url, token: huggingFaceToken).withProgress((progress) {
      _progressController.add(progress.toDouble());
    }).install();

    // 2. Load active inference model
    _model = await FlutterGemma.getActiveModel(
      maxTokens: maxTokens,
      preferredBackend: PreferredBackend.gpu,
    );

    _isReady = true;
    _progressController.add(100.0);
  }

  // ── One-shot generation ───────────────────────────────────────────────────

  /// Runs inference and returns the full response string.
  /// Supports optional multi-modal image input.
  Future<String> generate({
    required String systemPrompt,
    required String userPrompt,
    Uint8List? imageBytes,
  }) async {
    _assertReady();

    final chat = await _model!.createChat(systemInstruction: systemPrompt);

    final Message message;
    if (imageBytes != null) {
      message = Message.withImage(
        text: userPrompt,
        imageBytes: imageBytes,
        isUser: true,
      );
    } else {
      message = Message.text(text: userPrompt, isUser: true);
    }

    await chat.addQueryChunk(message);
    final response = await chat.generateChatResponse();

    // ModelResponse is a sealed class in 0.13.2
    if (response is TextResponse) return response.token;
    return '';
  }

  // ── Specialized Parsing ───────────────────────────────────────────────────

  /// Parses a receipt image directly into structured JSON.
  Future<Map<String, dynamic>> parseReceipt(Uint8List imageBytes) async {
    final response = await generate(
      systemPrompt: PromptTemplates.receiptPrompt,
      userPrompt: 'Extract financial data from this receipt image.',
      imageBytes: imageBytes,
    );
    return _safeParseJson(response);
  }

  /// Parses natural language voice text into structured JSON.
  Future<Map<String, dynamic>> parseVoice(String text) async {
    final response = await generate(
      systemPrompt: PromptTemplates.voicePrompt,
      userPrompt: text,
    );
    return _safeParseJson(response);
  }

  /// Parses a bank SMS message into structured JSON.
  Future<Map<String, dynamic>> parseSms(String message) async {
    final response = await generate(
      systemPrompt: PromptTemplates.smsPrompt,
      userPrompt: message,
    );
    return _safeParseJson(response);
  }

  // ── Internal Helpers ──────────────────────────────────────────────────────

  Map<String, dynamic> _safeParseJson(String rawResponse) {
    try {
      // Clean potential markdown or extra whitespace
      final cleaned = rawResponse
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return jsonDecode(cleaned) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  // ── Lifecycle & Maintenance ────────────────────────────────────────────────

  /// Streams tokens as they are generated.
  Stream<String> generateStream({
    required String systemPrompt,
    required String userPrompt,
    Uint8List? imageBytes,
  }) async* {
    _assertReady();

    final chat = await _model!.createChat(systemInstruction: systemPrompt);

    final Message message;
    if (imageBytes != null) {
      message = Message.withImage(
        text: userPrompt,
        imageBytes: imageBytes,
        isUser: true,
      );
    } else {
      message = Message.text(text: userPrompt, isUser: true);
    }

    await chat.addQueryChunk(message);

    // generateChatResponseAsync returns Stream<ModelResponse>
    await for (final response in chat.generateChatResponseAsync()) {
      if (response is TextResponse) yield response.token;
    }
  }

  /// Release model memory and close progress stream.
  Future<void> dispose() async {
    await _model?.close();
    _model = null;
    _isReady = false;
    // We don't necessarily close the broadcast controller here if the service
    // is a singleton, but if it's per-page it should be closed.
    // For this app, GemmaService is used via a long-lived provider.
  }

  void _assertReady() {
    if (!_isReady || _model == null) {
      throw StateError('GemmaService is not ready. Call initialize() first.');
    }
  }
}
