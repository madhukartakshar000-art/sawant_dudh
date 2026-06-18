import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:timezone/timezone.dart' as tz;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'whatsapp_notification_service.dart';

class PickupReminderService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iOSSettings =
        DarwinInitializationSettings();

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iOSSettings,
    );

    await _notificationsPlugin.initialize(settings);
  }

  /// Schedule pickup reminders every 15 minutes after pickup time
  static Future<void> schedulePickupReminders({
    required String userId,
    required String orderId,
    required DateTime pickupTime,
    required String phoneNumber,
  }) async {
    try {
      // Check if WhatsApp notifications are enabled
      final whatsappEnabled =
          await WhatsAppNotificationService.isWhatsAppNotificationEnabled(userId);

      // Schedule first reminder at pickup time
      await _scheduleReminderAtTime(
        orderId: orderId,
        phoneNumber: phoneNumber,
        scheduledTime: pickupTime,
        minutesOverdue: 0,
        whatsappEnabled: whatsappEnabled,
      );

      // Schedule reminders every 15 minutes for 2 hours after pickup time
      for (int i = 1; i <= 8; i++) {
        final reminderTime = pickupTime.add(Duration(minutes: 15 * i));
        await _scheduleReminderAtTime(
          orderId: orderId,
          phoneNumber: phoneNumber,
          scheduledTime: reminderTime,
          minutesOverdue: 15 * i,
          whatsappEnabled: whatsappEnabled,
        );
      }

      // Store reminder schedule in Firestore
      await FirebaseFirestore.instance
          .collection('order_reminders')
          .doc(orderId)
          .set({
            'order_id': orderId,
            'user_id': userId,
            'phone_number': phoneNumber,
            'pickup_time': pickupTime,
            'reminders_scheduled': true,
            'whatsapp_enabled': whatsappEnabled,
            'created_at': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error scheduling reminders: $e');
    }
  }

  static Future<void> _scheduleReminderAtTime({
    required String orderId,
    required String phoneNumber,
    required DateTime scheduledTime,
    required int minutesOverdue,
    required bool whatsappEnabled,
  }) async {
    try {
      final notificationId = (orderId + minutesOverdue.toString()).hashCode;

      // Send in-app notification
      await _notificationsPlugin.zonedSchedule(
        notificationId,
        'â° Pickup Reminder',
        'Your order $orderId is ready for pickup!',
        tz.TZDateTime.from(scheduledTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'pickup_reminders',
            'Pickup Reminders',
            channelDescription: 'Reminders for order pickups',
            importance: Importance.high,
            priority: Priority.high,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default.aiff',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      // Send WhatsApp notification if enabled
      if (whatsappEnabled) {
        await WhatsAppNotificationService.sendPickupReminder(
          phoneNumber: phoneNumber,
          orderId: orderId,
          minutesOverdue: minutesOverdue,
        );
      }
    } catch (e) {
      debugPrint('Error scheduling reminder at time: $e');
    }
  }

  /// Cancel all reminders for an order (when customer picks up)
  static Future<void> cancelPickupReminders(String orderId) async {
    try {
      // Remove from Firestore
      await FirebaseFirestore.instance
          .collection('order_reminders')
          .doc(orderId)
          .delete();

      debugPrint('Pickup reminders cancelled for order: $orderId');
    } catch (e) {
      debugPrint('Error cancelling reminders: $e');
    }
  }

  /// Send local notification immediately
  static Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'app_notifications',
      'App Notifications',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
    );

    const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iOSDetails,
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      notificationDetails,
    );
  }
}
