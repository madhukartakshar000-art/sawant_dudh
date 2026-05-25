import 'package:flutter/services.dart';

class HapticHelper {
  static void success() {
    HapticFeedback.heavyImpact();
  }

  static void light() {
    HapticFeedback.lightImpact();
  }

  static void error() {
    HapticFeedback.vibrate();
  }
}
