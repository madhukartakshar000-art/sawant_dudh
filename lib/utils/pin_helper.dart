class PinHelper {
  /// Generates a deterministic 4-digit PIN based on the order ID and the specified time.
  static String generatePin(String orderId, DateTime time) {
    // We use Year, Month, Day, and Hour.
    // This means the PIN changes exactly when the hour ticks over.
    int hash = orderId.hashCode ^ time.year ^ time.month ^ time.day ^ time.hour;
    int pinNum = hash.abs() % 9000 + 1000; // Ensures a 4 digit number between 1000 and 9999
    return pinNum.toString();
  }

  /// Validates the PIN, allowing the previous hour's PIN ONLY if we are in the first 5 minutes of the current hour.
  static bool isValidPin(String orderId, String inputPin) {
    final now = DateTime.now();
    
    // 1. Check current hour's PIN
    final currentPin = generatePin(orderId, now);
    if (inputPin == currentPin) {
      return true;
    }

    // 2. Buffer logic: If we are in the first 5 minutes of the hour, allow the previous hour's PIN.
    if (now.minute < 5) {
      final previousHour = now.subtract(const Duration(hours: 1));
      final previousPin = generatePin(orderId, previousHour);
      if (inputPin == previousPin) {
        return true;
      }
    }

    return false;
  }
}
