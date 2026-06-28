import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:math';

import '../screens/catalog_screen.dart';

class RepeatOrderCard extends StatelessWidget {
  final Color cardColor;
  final Color borderColor;
  final List<BoxShadow> shadow;
  final Color textColor;
  final Color subTextColor;

  const RepeatOrderCard({
    super.key,
    required this.cardColor,
    required this.borderColor,
    required this.shadow,
    required this.textColor,
    required this.subTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final orders = snapshot.data!.docs;
        if (orders.length < 5) return const SizedBox.shrink();

        // Check if the last 5 orders have the same items/quantities
        bool isRepeat = true;
        List<dynamic>? baseItems;
        double? baseTotal;

        for (int i = 0; i < 5; i++) {
          final data = orders[i].data() as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>?;
          final total = (data['totalAmount'] ?? 0.0).toDouble();

          if (items == null) {
            isRepeat = false;
            break;
          }

          if (i == 0) {
            baseItems = items;
            baseTotal = total;
          } else {
            if (total != baseTotal || !_compareItems(baseItems, items)) {
              isRepeat = false;
              break;
            }
          }
        }

        if (!isRepeat || baseItems == null) return const SizedBox.shrink();

        final firstItemName = baseItems.isNotEmpty ? baseItems[0]['name'] : "Milk";

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
                Colors.white,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2), width: 1.5),
            boxShadow: shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Iconsax.flash_1, color: Theme.of(context).colorScheme.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "YOUR DAILY RITUAL",
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                "Order your usual $firstItemName?",
                style: TextStyle(
                  color: textColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "You've ordered this consistently for 5 days.",
                style: TextStyle(color: subTextColor, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _placeRepeatOrder(context, baseItems!, baseTotal!),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text("BOOK NOW", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.0)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const CatalogScreen()));
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Icon(Iconsax.shopping_cart, color: Theme.of(context).colorScheme.primary),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  bool _compareItems(List<dynamic>? list1, List<dynamic>? list2) {
    if (list1 == null || list2 == null) return false;
    if (list1.length != list2.length) return false;

    // Sort to ensure order doesn't matter
    final s1 = List.from(list1)..sort((a, b) => a['productId'].compareTo(b['productId']));
    final s2 = List.from(list2)..sort((a, b) => a['productId'].compareTo(b['productId']));

    for (int i = 0; i < s1.length; i++) {
      if (s1[i]['productId'] != s2[i]['productId'] || s1[i]['quantity'] != s2[i]['quantity']) {
        return false;
      }
    }
    return true;
  }

  Future<void> _placeRepeatOrder(BuildContext context, List<dynamic> items, double total) async {
    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Repeat Order"),
        content: Text("Place order for ₹${total.toStringAsFixed(0)}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("CANCEL")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("CONFIRM")),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      final shortOrderId = 'SD-${Random().nextInt(9000) + 1000}';

      // Fetch shop metadata to check if operations are open
      final shopDoc = await FirebaseFirestore.instance.collection('metadata').doc('shop').get();
      final isOperationsOpen = shopDoc.exists ? (shopDoc.data()?['is_open'] ?? true) : true;
      
      // Determine the pickup time to use
      String pickupTimeToUse = '4:00 PM'; // Default time
      
      if (!isOperationsOpen) {
        // Operations are closed, use the shop's opening time for next pickup
        pickupTimeToUse = shopDoc.exists ? (shopDoc.data()?['open_time'] ?? '06:00 AM') : '06:00 AM';
      }

      await FirebaseFirestore.instance.collection('orders').add({
        'orderId': shortOrderId,
        'userPhone': user?.phoneNumber ?? 'Unknown',
        'userId': user?.uid,
        'items': items,
        'totalAmount': total,
        'paymentMethod': 'Pay at Counter (Repeat)',
        'status': 'PENDING',
        'createdAt': FieldValue.serverTimestamp(),
        'pickupTime': pickupTimeToUse,
        'isRescheduled': !isOperationsOpen, // Flag to indicate this was scheduled for next available time
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          !isOperationsOpen
              ? "Order $shortOrderId booked for ${shopDoc.data()?['open_time'] ?? '06:00 AM'}!"
              : "Order $shortOrderId Booked!"
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    }
  }
}
