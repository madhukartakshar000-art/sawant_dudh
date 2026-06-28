import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';

class VibodhFinancialLedgerScreen extends StatelessWidget {
  final VoidCallback onOpenDrawer;
  const VibodhFinancialLedgerScreen({super.key, required this.onOpenDrawer});

  Future<void> _settleDues(BuildContext context, String userId, String name, double amount) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text("Settle Dues", style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
          content: Text("Mark ₹$amount as paid and settle dues for $name?", style: GoogleFonts.inter()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text("CANCEL", style: GoogleFonts.inter(color: Colors.grey, fontWeight: FontWeight.w700)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text("SETTLE", style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ],
        );
      }
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'current_bill_total': 0.0,
        });

        // Optionally record the settlement as an order
        final orderRef = FirebaseFirestore.instance.collection('orders').doc();
        await orderRef.set({
          'orderId': orderRef.id.substring(0, 8).toUpperCase(),
          'userId': userId,
          'status': 'COMPLETED',
          'orderType': 'SETTLEMENT',
          'items': [{'name': 'Ledger Settlement', 'quantity': 1, 'price': amount}],
          'totalAmount': amount,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Dues settled successfully!'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error settling dues: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Financial Ledger',
          style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 20),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1, size: 22),
          onPressed: onOpenDrawer,
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('current_bill_total', isGreaterThan: 0)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error loading ledger: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Filter by role locally to avoid requiring a composite index
          final allDocs = snapshot.data?.docs ?? [];
          final customers = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['role'] == 'customer';
          }).toList();
          
          if (customers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Iconsax.tick_circle, size: 64, color: isDark ? Colors.white10 : Colors.black12),
                  const SizedBox(height: 16),
                  Text("All dues are settled!", style: GoogleFonts.inter(color: isDark ? Colors.white38 : Colors.black38, fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: customers.length,
            itemBuilder: (context, index) {
              final doc = customers[index];
              final data = doc.data() as Map<String, dynamic>;
              final phone = data['phone'] ?? 'Unknown';
              final name = data['name'] ?? phone;
              final balance = (data['current_bill_total'] ?? 0.0).toDouble();

              return Card(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Iconsax.wallet_money, color: Colors.orange),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 16, color: isDark ? Colors.white : Colors.black),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Due: ₹${balance.toStringAsFixed(0)}",
                              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _settleDues(context, doc.id, name, balance),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        child: Text("SETTLE", style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
