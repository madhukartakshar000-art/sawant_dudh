import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:iconsax/iconsax.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';

import '../utils/pin_helper.dart';
import '../l10n/app_strings.dart';

class LiveOrderCard extends StatefulWidget {
  final Color cardColor;
  final Color borderColor;
  final List<BoxShadow> shadow;
  final Color textColor;
  final Color subTextColor;

  const LiveOrderCard({
    super.key,
    required this.cardColor,
    required this.borderColor,
    required this.shadow,
    required this.textColor,
    required this.subTextColor,
  });

  @override
  State<LiveOrderCard> createState() => _LiveOrderCardState();
}

class _LiveOrderCardState extends State<LiveOrderCard> {
  Timer? _timer;
  late Stream<QuerySnapshot> _ordersStream;

  @override
  void initState() {
    super.initState();
    _ordersStream = FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
        .snapshots();
        
    // Rebuild every 10 seconds to ensure PIN ticks over at the hour boundary
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    
    return StreamBuilder<QuerySnapshot>(
      stream: _ordersStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error loading order: ${snapshot.error}', style: TextStyle(fontSize: 14.sp)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final allOrders = snapshot.data?.docs ?? [];
        final activeOrders = allOrders.where((doc) => (doc.data() as Map<String, dynamic>)['status'] != 'COLLECTED').toList();
        
        // Sort in memory by createdAt descending
        activeOrders.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aTime = aData['createdAt'] as Timestamp?;
          final bTime = bData['createdAt'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });

        if (activeOrders.isEmpty) {
          return Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: widget.cardColor,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: widget.borderColor),
              boxShadow: widget.shadow,
            ),
            child: Center(
              child: Text(
                strings.noActiveOrders,
                style: TextStyle(color: widget.subTextColor, fontSize: 14.sp),
              ),
            ),
          );
        }

        return Column(
          children: activeOrders.map((doc) {
            final orderData = doc.data() as Map<String, dynamic>;
            final items = orderData['items'] as List<dynamic>? ?? [];
            final status = orderData['status'] ?? 'PENDING';
            final orderId = orderData['orderId'] ?? '';
            
            // Compute rotating PIN!
            final pickupPin = PinHelper.generatePin(orderId, DateTime.now());

            String itemsText = items.map((e) => "${e['quantity']}x ${e['name']}").join(", ");
            if (itemsText.length > 35) {
              itemsText = "${itemsText.substring(0, 35)}...";
            }

            return Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 16.h),
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: widget.cardColor,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: widget.borderColor),
                boxShadow: widget.shadow,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Order #$orderId",
                          style: TextStyle(
                            color: widget.textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16.sp,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Builder(builder: (context) {
                          String pickupText = strings.deliveryToday;
                          if (orderData['deliveryDate'] != null) {
                            pickupText = "${strings.delivery}: ${orderData['deliveryDate']}";
                          }
                          if (orderData['pickupTime'] != null) {
                            pickupText += " @ ${orderData['pickupTime']}";
                          }
                          return Text(
                            pickupText,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.sp,
                            ),
                          );
                        }),
                        SizedBox(height: 4.h),
                        Text(
                          itemsText,
                          style: TextStyle(
                            color: widget.subTextColor,
                            fontSize: 12.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          "${strings.status}: ${status == 'PENDING' ? strings.pending : (status == 'COLLECTED' ? strings.collected : status)}",
                          style: TextStyle(
                            color: status == 'PENDING'
                                ? Colors.orange
                                : Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => Dialog(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                              child: Padding(
                                padding: EdgeInsets.all(32.w),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(strings.scanToCollect, style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black, letterSpacing: 1.5, fontSize: 16.sp)),
                                    SizedBox(height: 24.h),
                                    QrImageView(
                                      data: "$orderId:$pickupPin",
                                      version: QrVersions.auto,
                                      size: 200.w,
                                      backgroundColor: Colors.white,
                                    ),
                                    SizedBox(height: 24.h),
                                    Text(pickupPin, style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary, letterSpacing: 4.0)),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          color: Colors.white,
                          padding: EdgeInsets.all(4.w),
                          child: QrImageView(
                            data: "$orderId:$pickupPin",
                            version: QrVersions.auto,
                            size: 64.w,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          children: [
                            Icon(Iconsax.clock, size: 12.w, color: Theme.of(context).colorScheme.primary),
                            SizedBox(width: 4.w),
                            Text(
                              pickupPin,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
