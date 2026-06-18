import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/app_secrets.dart';

class WhatsAppNotificationService {
  static const String _baseUrl = 'https://api.twilio.com/2010-04-01/Accounts';

  /// Send order confirmation via WhatsApp
  static Future<void> sendOrderConfirmation({
    required String phoneNumber,
    required String orderId,
    required double amount,
    required DateTime pickupTime,
  }) async {
    final message = '''ðŸŽ‰ Order Confirmed!

Order ID: $orderId
Amount: â‚¹${amount.toStringAsFixed(2)}
Pickup Time: ${_formatTime(pickupTime)}

Your order is being prepared. You'll get a reminder when it's ready!

Shudh Dairy''';

    await _sendWhatsAppMessage(phoneNumber, message);
  }

  /// Send pickup ready notification
  static Future<void> sendPickupReadyNotification({
    required String phoneNumber,
    required String orderId,
  }) async {
    final message = '''ðŸ“¦ Your Order is Ready!

Order ID: $orderId
Your package has been packed and is ready for pickup.

â° Pickup window is ready. Come collect your order!

Shudh Dairy''';

    await _sendWhatsAppMessage(phoneNumber, message);
  }

  /// Send pickup reminder (called every 15 minutes after pickup time)
  static Future<void> sendPickupReminder({
    required String phoneNumber,
    required String orderId,
    required int minutesOverdue,
  }) async {
    final message = '''â° Pickup Reminder

Order ID: $orderId
Your pickup window started ${minutesOverdue > 0 ? '$minutesOverdue minutes ago' : 'now'}!

Please collect your order from our shop.

Shudh Dairy''';

    await _sendWhatsAppMessage(phoneNumber, message);
  }

  /// Generic WhatsApp message sender using Twilio
  static Future<void> _sendWhatsAppMessage(
    String phoneNumber,
    String messageBody,
  ) async {
    try {
      // Remove +91 if present, ensure proper format
      final cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
      final whatsappNumber = 'whatsapp:+91$cleanPhone';

      final twilioAccountSid = twilioSid; // From app_secrets.dart
      final twilioAuthToken = twilioToken; // From app_secrets.dart
      final twilioPhoneNumber = twilioWhatsAppNumber; // From app_secrets.dart

      final url = Uri.parse(
        '$_baseUrl/$twilioAccountSid/Messages.json',
      );

      final auth = 'Basic ${base64Encode(utf8.encode('$twilioAccountSid:$twilioAuthToken'))}';

      final response = await http.post(
        url,
        headers: {
          'Authorization': auth,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'From': twilioPhoneNumber,
          'To': whatsappNumber,
          'Body': messageBody,
        },
      );

      if (response.statusCode != 201) {
        throw Exception('WhatsApp API Error: ${response.body}');
      }

      // Log successful send
      await _logNotification(phoneNumber, 'sent', messageBody);
    } catch (e) {
      await _logNotification(phoneNumber, 'failed', 'Error: $e');
      debugPrint('WhatsApp Notification Error: $e');
    }
  }

  /// Log notification status to Firestore
  static Future<void> _logNotification(
    String phoneNumber,
    String status,
    String message,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('notification_logs').add({
        'phone_number': phoneNumber,
        'status': status,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error logging notification: $e');
    }
  }

  /// Check if user has WhatsApp notifications enabled
  static Future<bool> isWhatsAppNotificationEnabled(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final prefs = data['preferences'] as Map<String, dynamic>? ?? {};
        return prefs['whatsapp_notifications_enabled'] ?? false;
      }
      return false;
    } catch (e) {
      debugPrint('Error checking notification preference: $e');
      return false;
    }
  }

  static String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
