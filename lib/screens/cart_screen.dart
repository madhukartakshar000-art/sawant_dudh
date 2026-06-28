import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:math';

import '../screens/upi_payment_waiting_screen.dart';
import '../widgets/payment_sheet.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../services/offline_order_queue.dart';
import '../services/connectivity_service.dart';
import '../services/whatsapp_notification_service.dart';
import '../services/pickup_reminder_service.dart';

class CartScreen extends StatefulWidget {
  final Map<String, Map<String, dynamic>> cartMap;
  final DateTime? scheduledDate;

  const CartScreen({super.key, required this.cartMap, this.scheduledDate});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isProcessing = false;

  // ─── Pre-Booking Toggle ───────────────────────────────────────────────────
  final bool _isPreBooking = false;
  DateTime? _selectedDeliveryDate;
  final String _selectedSlot = '6:00 AM';

  // Same-day pickup times (existing behaviour)
  final List<String> _pickupTimes = [
    '4:00 PM',
    '4:30 PM',
    '5:00 PM',
    '5:30 PM',
    '6:00 PM',
    '6:30 PM',
    '7:00 PM',
    '7:30 PM',
    '8:00 PM',
    '8:30 PM',
    '9:00 PM',
  ];
  String _selectedPickupTime = '4:00 PM';

  @override
  void initState() {
    super.initState();
    // If launched from calendar with a future date, auto-enable pre-booking
    if (widget.scheduledDate != null) {
      final today = DateTime.now();
      final isFuture = widget.scheduledDate!.isAfter(
        DateTime(today.year, today.month, today.day),
      );
      if (isFuture) {
        _selectedDeliveryDate = widget.scheduledDate;
      }
    }
  }

  double get _calculateTotal {
    double total = 0;
    widget.cartMap.forEach((_, item) {
      total +=
          (item['data']['price'] ?? 0).toDouble() *
          (item['quantity'] as num).toDouble();
    });
    return total;
  }

  String _formatQty(double qty) {
    if (qty == qty.truncateToDouble()) return qty.toInt().toString();
    final s = qty.toStringAsFixed(3);
    return s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  String _volumeLabel(Map<String, dynamic> data, double qty) {
    final label = (data['unitLabel'] ?? '').toString();
    final match = RegExp(r'^([\d.]+)\s*([a-zA-Z]+)$').firstMatch(label.trim());
    if (match != null) {
      final value = double.parse(match.group(1)!);
      final unit = match.group(2)!.toLowerCase();
      final total = value * qty;
      if (unit == 'g' && total >= 1000) {
        return '${(total / 1000).toStringAsFixed(2)} kg';
      }
      if ((unit == 'liter' || unit == 'liters' || unit == 'l') ||
          (unit == 'ml' && total >= 1000)) {
        if (unit == 'ml') return '${(total / 1000).toStringAsFixed(2)} L';
        return '${total.toStringAsFixed(2)} L';
      }
      return '${total.toStringAsFixed(2)} ${match.group(2)}';
    }
    return '${_formatQty(qty)} × $label';
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _displayDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Parse pickup time string (e.g., "4:00 PM") to DateTime
  DateTime _parsePickupTime(String timeString, DateTime baseDate) {
    try {
      final parts = timeString.split(':');
      var hour = int.parse(parts[0]);
      final minute = int.parse(parts[1].split(' ')[0]);
      final period = timeString.contains('PM') ? 'PM' : 'AM';
      
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      
      return DateTime(baseDate.year, baseDate.month, baseDate.day, hour, minute);
    } catch (e) {
      debugPrint('Error parsing pickup time: $e');
      return baseDate.add(const Duration(hours: 2));
    }
  }

  Future<void> _openPaymentSheet(bool canUseCredit) async {
    // Validate pre-booking date
    if (_isPreBooking && _selectedDeliveryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a delivery date to pre-book.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final result = await PaymentSheet.show(
      context,
      amount: _calculateTotal,
      canUseCredit: canUseCredit,
      merchantUpiId: 'Q584381474@ybl',
      isPreBooking: _isPreBooking,
    );

    if (result == null || !mounted) return;
    await _placeOrder(result.method, upiId: result.upiId, txnId: result.txnId);
  }

  Future<void> _placeOrder(
    String method, {
    String? upiId,
    String? txnId,
  }) async {
    setState(() => _isProcessing = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final shortOrderId = 'SD-${Random().nextInt(9000) + 1000}';

      // ─── CHECK IF ONLINE ─────────────────────────────────────────
      final isOnline = ConnectivityService().isOnline;
      
      // Prepare order data (common to both online and offline)
      final bool isActualPrebook =
          _isPreBooking && _selectedDeliveryDate != null;
      final bool isUpiPending = method == 'upi_pending';

      String orderStatus;
      if (isUpiPending) {
        orderStatus = 'PAYMENT_AWAITING';
      } else if (isActualPrebook) {
        orderStatus = 'PREBOOKED';
      } else {
        orderStatus = 'PENDING';
      }

      String pickupTimeToUse = _selectedPickupTime;
      if (!isActualPrebook && isOnline) {
        final shopDoc = await FirebaseFirestore.instance
            .collection('metadata')
            .doc('shop')
            .get();
        final isOperationsOpen = shopDoc.exists
            ? (shopDoc.data()?['is_open'] ?? true)
            : true;
        if (!isOperationsOpen) {
          final openTime = shopDoc.exists
              ? (shopDoc.data()?['open_time'] ?? '06:00 AM')
              : '06:00 AM';
          pickupTimeToUse = openTime;
        }
      } else {
        pickupTimeToUse = _selectedSlot;
      }

      final orderItems = widget.cartMap.entries
          .map(
            (e) => {
              'productId': e.key,
              'name': e.value['data']['name'],
              'price': e.value['data']['price'],
              'quantity': e.value['quantity'],
            },
          )
          .toList();

      final deliveryDateStr = isActualPrebook
          ? _formatDate(_selectedDeliveryDate!)
          : (widget.scheduledDate != null
                ? _formatDate(widget.scheduledDate!)
                : null);

      final orderData = {
        'orderId': shortOrderId,
        'userPhone': user?.phoneNumber ?? 'Unknown',
        'userId': user?.uid,
        'items': orderItems,
        'totalAmount': _calculateTotal,
        'paymentMethod': method,
        'upiId': upiId,
        'transactionId': txnId,
        'status': orderStatus,
        'isPreBooked': isActualPrebook,
        'createdAt': DateTime.now().toIso8601String(),
        'deliveryDate': deliveryDateStr,
        'pickupTime': pickupTimeToUse,
      };

      // ─── IF OFFLINE, QUEUE THE ORDER ──────────────────────────────
      if (!isOnline) {
        await OfflineOrderQueue.queueOrder(orderData);
        widget.cartMap.clear();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order queued! Will be submitted when network is available.'),
            backgroundColor: Colors.orange.shade700,
            duration: const Duration(seconds: 4),
          ),
        );

        Navigator.of(context).pop();
        setState(() => _isProcessing = false);
        return;
      }

      // ─── IF ONLINE, SUBMIT TO FIRESTORE ──────────────────────────
      late final DocumentReference docRef;
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        Map<String, DocumentSnapshot> productSnapshots = {};
        for (var item in orderItems) {
          final productId = (item['productId'] as String).split('_')[0];
          final pRef = FirebaseFirestore.instance
              .collection('products')
              .doc(productId);
          final pSnap = await transaction.get(pRef);
          if (!pSnap.exists) throw Exception('Product not found: $productId');
          productSnapshots[productId] = pSnap;
        }

        for (var item in orderItems) {
          final productId = (item['productId'] as String).split('_')[0];
          final pSnap = productSnapshots[productId]!;
          final data = pSnap.data() as Map<String, dynamic>;
          final currentStock =
              (data['stockQuantity'] as num?)?.toDouble() ?? 0.0;
          final requested = (item['quantity'] as num).toDouble();

          if (currentStock < requested) {
            throw Exception('Out of stock: ${item['name']}. Only $currentStock left.');
          }

          transaction.update(pSnap.reference, {
            'stockQuantity': currentStock - requested,
          });
        }

        final newOrderRef = FirebaseFirestore.instance
            .collection('orders')
            .doc();
        transaction.set(newOrderRef, {
          'orderId': shortOrderId,
          'userPhone': user?.phoneNumber ?? 'Unknown',
          'userId': user?.uid,
          'items': orderItems,
          'totalAmount': _calculateTotal,
          'paymentMethod': method,
          'upiId': upiId,
          'transactionId': txnId,
          'status': orderStatus,
          'isPreBooked': isActualPrebook,
          'createdAt': FieldValue.serverTimestamp(),
          'deliveryDate': deliveryDateStr,
          'pickupTime': pickupTimeToUse,
        });
        docRef = newOrderRef;
      });

      if (!mounted) return;
      widget.cartMap.clear();

      // ─── SEND WHATSAPP NOTIFICATION & SCHEDULE REMINDERS ──────────
      final userPhone = user?.phoneNumber ?? 'Unknown';
      try {
        // Parse pickup time to DateTime
        final now = DateTime.now();
        final baseDate = isActualPrebook ? (_selectedDeliveryDate ?? now) : now;
        final pickupDateTime = _parsePickupTime(pickupTimeToUse, baseDate);
        
        // Send order confirmation via WhatsApp
        await WhatsAppNotificationService.sendOrderConfirmation(
          phoneNumber: userPhone,
          orderId: shortOrderId,
          amount: _calculateTotal,
          pickupTime: pickupDateTime,
        );

        // Schedule pickup reminders if notifications enabled
        final userPrefs = await FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .get();
        
        final isWhatsAppEnabled = userPrefs['preferences.whatsapp_notifications_enabled'] ?? false;

        if (isWhatsAppEnabled) {
          await PickupReminderService.schedulePickupReminders(
            userId: user?.uid ?? 'unknown',
            orderId: shortOrderId,
            pickupTime: pickupDateTime,
            phoneNumber: userPhone,
          );
        }
      } catch (e) {
        debugPrint('WhatsApp notification error: $e');
        // Don't fail the order due to notification error
      }

      if (!mounted) return;

      if (isUpiPending) {
        // Navigate to waiting screen — order is placed, now waiting for admin confirmation
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => UpiPaymentWaitingScreen(
              orderId: shortOrderId,
              firestoreDocId: docRef.id,
              amount: _calculateTotal,
              merchantUpiId: 'Q584381474@ybl',
              customerUpiId: upiId ?? '',
              txnRef: txnId ?? shortOrderId,
            ),
          ),
        );
      } else {
        final msg = isActualPrebook
            ? 'Pre-booked! #$shortOrderId for ${_displayDate(_selectedDeliveryDate!)} @ $_selectedSlot'
            : 'Order #$shortOrderId Confirmed!';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              msg,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            backgroundColor: isActualPrebook
                ? AppPalette.amber
                : AppPalette.primary,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Checkout Failed: $e',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = Theme.of(context).colorScheme.surface;
    final textColor = isDark ? AppPalette.darkInk : AppPalette.ink;
    final subTextColor = isDark ? AppPalette.darkInkMuted : AppPalette.inkMuted;
    final cartItems = widget.cartMap.values.toList();
    final strings = AppStrings.of(context);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.cart,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            if (widget.scheduledDate != null)
              Text(
                'Scheduled for: ${_displayDate(widget.scheduledDate!)}',
                style: TextStyle(
                  color: subTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
      body: cartItems.isEmpty
          ? Center(
              child: Text(
                strings.emptyCart,
                style: TextStyle(color: subTextColor),
              ),
            )
          : Column(
              children: [
                // ── Cart items list ───────────────────────────────────────
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      final data = item['data'];
                      final qty = (item['quantity'] as num).toDouble();
                      final price = (data['price'] ?? 0).toDouble();
                      final volume = _volumeLabel(data, qty);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark ? AppPalette.darkBorder : AppPalette.border,
                          ),
                          boxShadow: isDark ? null : AppPalette.cardShadow(),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Iconsax.shopping_bag,
                                  color: primaryColor, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['name'] ?? '',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$volume  •  ₹${price.toStringAsFixed(0)} / unit',
                                    style: TextStyle(
                                      color: subTextColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${(price * qty).toStringAsFixed(0)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // ── Bottom panel ─────────────────────────────────────────
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    double currentBill = 0.0;
                    double creditLimit = 0.0;

                    if (snapshot.hasData && snapshot.data!.exists) {
                      final d = snapshot.data!.data() as Map<String, dynamic>;
                      currentBill = (d['current_bill_total'] ?? 0.0).toDouble();
                      creditLimit = (d['credit_limit'] ?? 0.0).toDouble();
                    }

                    final canUseCredit =
                        creditLimit > 0 &&
                        (creditLimit - currentBill) >= _calculateTotal;

                    return Container(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        border: Border(
                          top: BorderSide(
                            color: isDark
                                ? primaryColor.withValues(alpha: 0.2)
                                : AppPalette.border,
                          ),
                        ),
                      ),
                      child: SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── PRE-BOOKING TOGGLE ──────────────────────
                            const SizedBox.shrink(),

                            // ── SAME-DAY PICKUP TIME (shown only if not pre-booking) ──
                            if (!_isPreBooking) ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.delivery,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: subTextColor,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.black26
                                          : const Color(0xFFF3F4F6),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isDark
                                            ? primaryColor.withValues(
                                                alpha: 0.3,
                                              )
                                            : const Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _selectedPickupTime,
                                        dropdownColor: cardColor,
                                        icon: Icon(
                                          Iconsax.clock,
                                          color: primaryColor,
                                        ),
                                        style: TextStyle(
                                          color: textColor,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                        ),
                                        onChanged: (String? newValue) {
                                          if (newValue != null) {
                                            setState(
                                              () => _selectedPickupTime =
                                                  newValue,
                                            );
                                          }
                                        },
                                        items: _pickupTimes
                                            .map<DropdownMenuItem<String>>(
                                              (String value) =>
                                                  DropdownMenuItem<String>(
                                                    value: value,
                                                    child: Text(value),
                                                  ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 16),

                            // ── TOTAL ────────────────────────────────────
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.total,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: subTextColor,
                                  ),
                                ),
                                Text(
                                  '₹${_calculateTotal.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),

                            // Credit warning
                            if (creditLimit > 0 && !canUseCredit)
                              Container(
                                margin: const EdgeInsets.only(top: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.red.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Iconsax.danger,
                                      color: Colors.red,
                                      size: 16,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Credit limit reached. Please pay via UPI or Card.',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            const SizedBox(height: 16),

                            // ── CTA BUTTON ───────────────────────────────
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: _isProcessing
                                    ? null
                                    : () => _openPaymentSheet(canUseCredit),
                                icon: _isProcessing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        _isPreBooking
                                            ? Iconsax.calendar_add
                                            : Iconsax.card,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                label: Text(
                                  _isProcessing
                                      ? 'Processing...'
                                      : _isPreBooking
                                      ? 'Confirm Pre-Booking'
                                      : strings.placeOrder,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isPreBooking
                                      ? const Color(0xFFF59E0B)
                                      : primaryColor,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      (_isPreBooking
                                              ? const Color(0xFFF59E0B)
                                              : primaryColor)
                                          .withValues(alpha: 0.6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
