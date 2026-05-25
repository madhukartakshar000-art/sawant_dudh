import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class ChronosHashEngine {
  /// Returns the current Unix hour (hours since epoch in UTC to avoid timezone shifts)
  static int getCurrentUnixHour() {
    return DateTime.now().toUtc().millisecondsSinceEpoch ~/ 3600000;
  }

  /// Generates a 4-digit PIN using SHA-256(secret + targetHour)
  static String generatePin(String secret, {int hourOffset = 0}) {
    final int targetHour = getCurrentUnixHour() + hourOffset;
    
    // Memory Optimization: Direct byte arrays to avoid intermediate string concatenations
    final secretBytes = utf8.encode(secret);
    final timeBytes = utf8.encode(targetHour.toString());
    
    final input = Uint8List(secretBytes.length + timeBytes.length);
    input.setAll(0, secretBytes);
    input.setAll(secretBytes.length, timeBytes);
    
    final digest = sha256.convert(input);
    
    // Extract first 4 bytes to compute a deterministic integer
    final bytes = digest.bytes;
    final int value = (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];
    
    // Modulo 10000 for a 4-digit PIN
    final int pinInt = (value.abs() % 10000);
    return pinInt.toString().padLeft(4, '0');
  }

  /// Validates a given PIN against the current and previous hour (Grace Period)
  static bool validatePin(String secret, String providedPin) {
    if (generatePin(secret) == providedPin) return true;
    if (generatePin(secret, hourOffset: -1) == providedPin) return true;
    return false;
  }
}
