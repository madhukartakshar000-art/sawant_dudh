import 'package:flutter/services.dart';

class NativeUpi {
  static const MethodChannel _channel = MethodChannel('sawant_dairy/upi');

  /// Starts a UPI transaction.
  /// The [appPackage] is optional. If provided, it tries to launch a specific app
  /// (e.g. 'com.google.android.apps.nbu.paisa.user' for GPay).
  /// If [appPackage] is null, the system chooser will open.
  static Future<Map<String, dynamic>> startTransaction({
    required String receiverUpiId,
    required String receiverName,
    required String transactionRefId,
    required String transactionNote,
    required double amount,
    String? appPackage,
  }) async {
    try {
      final result = await _channel.invokeMethod('startTransaction', {
        'receiverUpiId': receiverUpiId,
        'receiverName': receiverName,
        'transactionRefId': transactionRefId,
        'transactionNote': transactionNote,
        'amount': amount.toStringAsFixed(2),
        'appPackage': appPackage,
      });
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      return {
        'status': 'FAILED',
        'code': e.code,
        'message': e.message,
      };
    }
  }
  static Future<List<Map<String, String>>> getInstalledUpiApps() async {
    try {
      final List<dynamic> result = await _channel.invokeMethod('getInstalledUpiApps');
      return result.map((e) => Map<String, String>.from(e)).toList();
    } catch (e) {
      return [];
    }
  }
}
