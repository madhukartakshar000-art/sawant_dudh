import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';

class VibodhTransactionsScreen extends StatelessWidget {
  final VoidCallback onOpenDrawer;
  const VibodhTransactionsScreen({super.key, required this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Transactions',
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
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .limit(100)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error loading transactions: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Filter by status locally to avoid requiring a composite index in Firestore
          final allDocs = snapshot.data?.docs ?? [];
          final orders = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['status'] == 'DELIVERED';
          }).toList();
          
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Iconsax.receipt_2, size: 64, color: isDark ? Colors.white10 : Colors.black12),
                  const SizedBox(height: 16),
                  Text("No paid transactions yet.", style: GoogleFonts.inter(color: isDark ? Colors.white38 : Colors.black38, fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final data = doc.data() as Map<String, dynamic>;
              final orderId = data['orderId'] ?? '---';
              final orderType = data['orderType'] ?? 'CASH';
              final userId = data['userId'] ?? 'Unknown';
              final totalAmount = (data['totalAmount'] ?? 0.0).toDouble();
              final time = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
              
              String dateStr = "${time.day}/${time.month}/${time.year} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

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
                          color: orderType == 'LEDGER' 
                              ? Colors.purple.withValues(alpha: 0.1) 
                              : Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          orderType == 'LEDGER' ? Iconsax.wallet_money : Iconsax.money,
                          color: orderType == 'LEDGER' ? Colors.purple : Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "#$orderId",
                              style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w900, fontSize: 16, color: isDark ? Colors.white : Colors.black),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              orderType == 'LEDGER' ? "Ledger: $userId" : "Walk-in Cash",
                              style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "₹${totalAmount.toStringAsFixed(0)}",
                            style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 18, color: isDark ? Colors.white : Colors.black),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dateStr,
                            style: GoogleFonts.inter(fontSize: 10, color: Colors.grey),
                          ),
                        ],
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
