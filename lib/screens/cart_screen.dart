import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

import '../screens/upi_payment_waiting_screen.dart';
import '../widgets/payment_sheet.dart';
import '../l10n/app_strings.dart';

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
  bool _isPreBooking = false;
  DateTime? _selectedDeliveryDate;
  String _selectedSlot = '6:00 AM';

  // Available time slots for pre-booking
  final List<String> _timeSlots = [
    '6:00 AM',
    '6:30 AM',
    '7:00 AM',
    '7:30 AM',
    '8:00 AM',
    '8:30 AM',
    '9:00 AM',
    '9:30 AM',
    '10:00 AM',
    '4:00 PM',
    '4:30 PM',
    '5:00 PM',
    '5:30 PM',
    '6:00 PM',
    '6:30 PM',
    '7:00 PM',
  ];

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

  Future<void> _pickDeliveryDate() async {
    final today = DateTime.now();
    final firstDate = today.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeliveryDate ?? firstDate,
      firstDate: firstDate,
      lastDate: today.add(const Duration(days: 30)),
      helpText: 'Select Delivery Date',
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: Theme.of(context).colorScheme.primary,
                    onPrimary: Colors.white,
                    surface: const Color(0xFF1F2937),
                    onSurface: Colors.white,
                  )
                : ColorScheme.light(
                    primary: Theme.of(context).colorScheme.primary,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDeliveryDate = picked);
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
      merchantUpiId: 'sudhakarshinde2905@oksbi',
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

      // Determine order status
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

      // For same-day: check shop open status
      String pickupTimeToUse = _selectedPickupTime;
      if (!isActualPrebook) {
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

      late final DocumentReference docRef;
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        Map<String, DocumentSnapshot> productSnapshots = {};
        for (var item in orderItems) {
          final productId = (item['productId'] as String).split('_')[0];
          final pRef = FirebaseFirestore.instance
              .collection('products')
              .doc(productId);
          final pSnap = await transaction.get(pRef);
          if (!pSnap.exists) throw Exception('Product not found: ');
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
            throw Exception('Out of stock: . Only  left.');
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

      if (isUpiPending) {
        // Navigate to waiting screen — order is placed, now waiting for admin confirmation
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => UpiPaymentWaitingScreen(
              orderId: shortOrderId,
              firestoreDocId: docRef.id,
              amount: _calculateTotal,
              merchantUpiId: 'sudhakarshinde2905@oksbi',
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
                ? const Color(0xFFF59E0B)
                : const Color(0xFF2563EB),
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
    final textColor = isDark ? Colors.white : const Color(0xFF1B2418);
    final subTextColor = isDark
        ? const Color(0xFFA8B5A2)
        : const Color(0xFF4A6741).withValues(alpha: 0.7);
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
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? primaryColor.withValues(alpha: 0.2)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['name'] ?? '',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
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
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₹${(price * qty).toStringAsFixed(0)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: primaryColor,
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
                        boxShadow: isDark
                            ? []
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, -4),
                                ),
                              ],
                        border: isDark
                            ? Border(
                                top: BorderSide(
                                  color: primaryColor.withValues(alpha: 0.2),
                                ),
                              )
                            : null,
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
                                          Icons.access_time_rounded,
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
                                      Icons.warning_amber_rounded,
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
                                            ? Icons.bookmark_add_rounded
                                            : Icons.payment_rounded,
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

  Widget _buildPreBookingToggle(
    bool isDark,
    Color textColor,
    Color subTextColor,
    Color primaryColor,
    Color cardColor,
  ) {
    final amber = const Color(0xFFF59E0B);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: _isPreBooking
            ? amber.withValues(alpha: 0.08)
            : (isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF9FAFB)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isPreBooking
              ? amber.withValues(alpha: 0.4)
              : (isDark ? Colors.white12 : const Color(0xFFE5E7EB)),
          width: _isPreBooking ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          // Toggle Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _isPreBooking
                        ? amber.withValues(alpha: 0.15)
                        : (isDark ? Colors.white10 : const Color(0xFFF3F4F6)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.bookmark_add_rounded,
                    size: 18,
                    color: _isPreBooking ? amber : subTextColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pre-Book for Later',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Schedule delivery for a future date',
                        style: TextStyle(color: subTextColor, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _isPreBooking,
                  activeThumbColor: amber,
                  onChanged: (val) {
                    setState(() {
                      _isPreBooking = false;
                      if (!val) _selectedDeliveryDate = null;
                    });
                  },
                ),
              ],
            ),
          ),

          // Expanded: date + slot selector
          if (_isPreBooking) ...[
            Divider(height: 1, color: amber.withValues(alpha: 0.2)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date picker row
                  GestureDetector(
                    onTap: _pickDeliveryDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: amber.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: amber,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _selectedDeliveryDate != null
                                  ? '${_selectedDeliveryDate!.day.toString().padLeft(2, '0')}/${_selectedDeliveryDate!.month.toString().padLeft(2, '0')}/${_selectedDeliveryDate!.year}'
                                  : 'Tap to select delivery date',
                              style: TextStyle(
                                color: _selectedDeliveryDate != null
                                    ? textColor
                                    : subTextColor,
                                fontWeight: _selectedDeliveryDate != null
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: subTextColor,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Time slot chips
                  Text(
                    'DELIVERY SLOT',
                    style: TextStyle(
                      color: amber,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _timeSlots.map((slot) {
                      final isSelected = slot == _selectedSlot;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedSlot = slot),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? amber
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.07)
                                      : Colors.white),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? amber
                                  : (isDark
                                        ? Colors.white12
                                        : const Color(0xFFE5E7EB)),
                            ),
                          ),
                          child: Text(
                            slot,
                            style: TextStyle(
                              color: isSelected ? Colors.white : subTextColor,
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
