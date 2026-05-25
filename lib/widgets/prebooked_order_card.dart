import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PreBookedOrderCard extends StatelessWidget {
  final Color cardColor;
  final Color borderColor;
  final List<BoxShadow> shadow;
  final Color textColor;
  final Color subTextColor;

  const PreBookedOrderCard({
    super.key,
    required this.cardColor,
    required this.borderColor,
    required this.shadow,
    required this.textColor,
    required this.subTextColor,
  });

  Future<void> _cancelBooking(BuildContext context, String docId, String orderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Cancel Booking?',
          style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF0F172A)),
        ),
        content: Text(
          'Are you sure you want to cancel order #$orderId? This cannot be undone.',
          style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Order', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Cancel Booking', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('orders').doc(docId).update({
        'status': 'CANCELLED',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': 'customer',
      });
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'PREBOOKED':
        return const Color(0xFFF59E0B);
      case 'CONFIRMED':
        return const Color(0xFF10B981);
      case 'CANCELLED':
        return Colors.red;
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'PREBOOKED':
        return Icons.schedule_rounded;
      case 'CONFIRMED':
        return Icons.check_circle_rounded;
      case 'CANCELLED':
        return Icons.cancel_rounded;
      default:
        return Icons.info_rounded;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'PREBOOKED':
        return 'Awaiting Confirmation';
      case 'CONFIRMED':
        return 'Confirmed ✓';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: ['PREBOOKED', 'CONFIRMED'])
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data?.docs ?? [];

        // Sort by deliveryDate ascending (earliest first)
        final sorted = [...docs];
        sorted.sort((a, b) {
          final aDate = (a.data() as Map<String, dynamic>)['deliveryDate'] ?? '';
          final bDate = (b.data() as Map<String, dynamic>)['deliveryDate'] ?? '';
          return aDate.compareTo(bDate);
        });

        if (sorted.isEmpty) return const SizedBox.shrink();

        return Column(
          children: sorted.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final orderId = data['orderId'] ?? '';
            final items = data['items'] as List<dynamic>? ?? [];
            final status = data['status'] ?? 'PREBOOKED';
            final deliveryDate = data['deliveryDate'] ?? '—';
            final pickupTime = data['pickupTime'] ?? '';
            final totalAmount = data['totalAmount'] ?? 0;
            final paymentMethod = data['paymentMethod'] ?? 'counter';
            final canCancel = status == 'PREBOOKED';

            String itemsText = items.map((e) => '${e['quantity']}x ${e['name']}').join(', ');
            if (itemsText.length > 40) itemsText = '${itemsText.substring(0, 40)}…';

            final statusColor = _statusColor(status);
            final statusIcon = _statusIcon(status);

            return Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 12.h),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: statusColor.withValues(alpha: 0.3), width: 1.5),
                boxShadow: shadow,
              ),
              child: Column(
                children: [
                  // Status Header
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
                    ),
                    child: Row(
                      children: [
                        Icon(statusIcon, size: 14.r, color: statusColor),
                        SizedBox(width: 6.w),
                        Text(
                          _statusLabel(status),
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            'PRE-BOOKED',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Order Body
                  Padding(
                    padding: EdgeInsets.all(16.w),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Order #$orderId',
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.sp,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded, size: 12.r, color: Theme.of(context).colorScheme.primary),
                                  SizedBox(width: 4.w),
                                  Text(
                                    '$deliveryDate${pickupTime.isNotEmpty ? ' @ $pickupTime' : ''}',
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                itemsText,
                                style: TextStyle(color: subTextColor, fontSize: 12.sp),
                              ),
                              SizedBox(height: 8.h),
                              Row(
                                children: [
                                  Icon(
                                    paymentMethod == 'counter' ? Icons.storefront_outlined : Icons.account_balance_wallet_outlined,
                                    size: 12.r,
                                    color: paymentMethod == 'counter' ? Colors.orange : const Color(0xFF10B981),
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    paymentMethod == 'counter' ? 'Pay at Counter' : 'Paid via UPI',
                                    style: TextStyle(
                                      color: paymentMethod == 'counter' ? Colors.orange : const Color(0xFF10B981),
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${totalAmount.toString()}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 20.sp,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            if (canCancel)
                              GestureDetector(
                                onTap: () => _cancelBooking(context, doc.id, orderId),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8.r),
                                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                                  ),
                                  child: Text(
                                    'Cancel',
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
