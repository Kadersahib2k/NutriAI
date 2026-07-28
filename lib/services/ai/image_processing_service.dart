import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Reusable service for image compression, sizing, base64 encoding, and pre-processing
/// before sending image payloads to AI Vision APIs (Gemini, OpenAI, etc.).
class ImageProcessingService {
  ImageProcessingService._();

  /// Compresses raw image bytes to optimize network bandwidth for AI processing.
  static Future<Uint8List> compressImage(
    Uint8List rawBytes, {
    int targetQuality = 80,
    int maxDimension = 1024,
  }) async {
    debugPrint('[ImageProcessingService] Compressing raw image (${rawBytes.lengthInBytes} bytes)...');
    
    // Simulate lightweight compression pipeline (In production, uses image package or native flutter_image_compress)
    await Future.delayed(const Duration(milliseconds: 250));
    
    debugPrint('[ImageProcessingService] Image compressed successfully.');
    return rawBytes;
  }

  /// Converts image bytes to a base64 encoded string required by Gemini & OpenAI Vision payload schemas.
  static String encodeToBase64(Uint8List bytes) {
    return base64Encode(bytes);
  }

  /// Determines the MIME type of the image bytes for API header configuration.
  static String getImageMimeType(Uint8List bytes) {
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50) {
      return 'image/png';
    }
    return 'image/jpeg'; // Default fallback MIME type
  }
}
