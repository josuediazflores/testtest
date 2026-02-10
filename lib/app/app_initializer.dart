import 'package:flutter/foundation.dart';
import 'package:runanywhere/runanywhere.dart';
import 'package:runanywhere_llamacpp/runanywhere_llamacpp.dart';
import 'package:runanywhere_onnx/runanywhere_onnx.dart';

class AppInitializer {
  static Future<void> initialize() async {
    try {
      // Step 1: Initialize core SDK
      await RunAnywhere.initialize();
      debugPrint('SDK: RunAnywhere initialized');

      // Step 2: Register backends BEFORE adding models
      await LlamaCpp.register();
      debugPrint('SDK: LlamaCpp backend registered');

      await Onnx.register();
      debugPrint('SDK: ONNX backend registered');

      // Step 3: Register the LLM model
      RunAnywhere.registerModel(
        id: 'lfm2-350m-q4_k_m',
        name: 'LiquidAI LFM2 350M',
        url: Uri.parse('https://huggingface.co/LiquidAI/LFM2-350M-GGUF/resolve/main/LFM2-350M-Q4_K_M.gguf'),
        framework: InferenceFramework.llamaCpp,
        memoryRequirement: 250000000,
      );

      debugPrint('SDK: Model registered successfully');
    } catch (e) {
      debugPrint('SDK: Initialization failed: $e');
      rethrow;
    }
  }
}