import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

class OfflineOrderQueue {
  static const String _queueKey = 'pending_orders_queue';

  /// Save order to queue for later processing
  static Future<void> queueOrder(Map<String, dynamic> orderData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];
      
      orderData['queued_at'] = DateTime.now().toIso8601String();
      queue.add(jsonEncode(orderData));
      
      await prefs.setStringList(_queueKey, queue);
      debugPrint('OFFLINE: Order queued. Total pending: ${queue.length}');
    } catch (e) {
      debugPrint('OFFLINE ERROR: Failed to queue order: $e');
    }
  }

  /// Get all queued orders
  static Future<List<Map<String, dynamic>>> getPendingOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];
      
      return queue
          .map((json) => jsonDecode(json) as Map<String, dynamic>)
          .toList();
    } catch (e) {
      debugPrint('OFFLINE ERROR: Failed to get queued orders: $e');
      return [];
    }
  }

  /// Remove order from queue (after successful submission)
  static Future<void> removeOrder(String queuedAt) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];
      
      queue.removeWhere((json) {
        final order = jsonDecode(json) as Map<String, dynamic>;
        return order['queued_at'] == queuedAt;
      });
      
      await prefs.setStringList(_queueKey, queue);
      debugPrint('OFFLINE: Removed order from queue. Remaining: ${queue.length}');
    } catch (e) {
      debugPrint('OFFLINE ERROR: Failed to remove order: $e');
    }
  }

  /// Clear all queued orders
  static Future<void> clearQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_queueKey);
      debugPrint('OFFLINE: Queue cleared');
    } catch (e) {
      debugPrint('OFFLINE ERROR: Failed to clear queue: $e');
    }
  }

  /// Get number of pending orders
  static Future<int> getPendingCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];
      return queue.length;
    } catch (e) {
      return 0;
    }
  }
}
