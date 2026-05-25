import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; 

import '../widgets/custom_drawer.dart';
import '../widgets/live_order_card.dart';
import '../widgets/repeat_order_card.dart';
import '../widgets/prebooked_order_card.dart';

import '../widgets/banner_map_section.dart';
import '../l10n/app_strings.dart';


class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Theme-Aware Variables
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = Theme.of(context).colorScheme.surface;
    final textColor = isDark ? Colors.white : const Color(0xFF1B2418);
    final subTextColor = isDark
        ? const Color(0xFFA8B5A2)
        : const Color(0xFF4A6741).withValues(alpha: 0.7);
    final borderColor = isDark
        ? const Color(0xFF6B8E23).withValues(alpha: 0.3)
        : const Color(0xFFE5E7EB);
    final shadow = [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ];

    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: bgColor,
      drawer: const CustomDrawer(),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── THE FLOATING BRAND STACK ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Stack(
                children: [
                  BannerMapSection(subTextColor: subTextColor, isAdmin: false),
                  
                  // FLOATING MENU BUTTON
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Builder(
                      builder: (BuildContext context) {
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.8),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.menu_rounded, color: Color(0xFF1B2418), size: 24),
                            onPressed: () => Scaffold.of(context).openDrawer(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ── CONTENT AREA ───────────────────────────────────────────────
            Expanded(
              child: _buildCustomerContent(context, cardColor, borderColor, shadow, textColor, subTextColor, strings),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerContent(BuildContext context, Color cardColor, Color borderColor, List<BoxShadow> shadow, Color textColor, Color subTextColor, AppStrings strings) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          RepeatOrderCard(
            cardColor: cardColor,
            borderColor: borderColor,
            shadow: shadow,
            textColor: textColor,
            subTextColor: subTextColor,
          ),
          const SizedBox(height: 32),

          // ── UPCOMING PRE-BOOKINGS ───────────────────────────────────────
          _UpcomingPreBookingsSection(
            cardColor: cardColor,
            borderColor: borderColor,
            shadow: shadow,
            textColor: textColor,
            subTextColor: subTextColor,
          ),

          _buildSectionHeader(strings.latestOrder, subTextColor),

          LiveOrderCard(
            cardColor: cardColor,
            borderColor: borderColor,
            shadow: shadow,
            textColor: textColor,
            subTextColor: subTextColor,
          ),
          const SizedBox(height: 32),

          // THE TRUST PROTOCOL: LEDGER SETTLEMENT
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
                return const SizedBox.shrink();
              }

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final currentBill = double.tryParse((data['current_bill_total'] ?? 0.0).toString()) ?? 0.0;
              final creditLimit = double.tryParse((data['credit_limit'] ?? 0.0).toString()) ?? 0.0;

              if (creditLimit <= 0) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader("LEDGER SETTLEMENT", subTextColor),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24.0),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3), width: 1.5),
                      boxShadow: shadow,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("₹$currentBill", style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: textColor)),
                            const SizedBox(height: 4),
                            Text("UNSETTLED DUES", style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.primary, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
                          ],
                        ),
                        OutlinedButton(
                          onPressed: () {},
                          style: OutlinedButton.styleFrom(side: BorderSide(color: textColor.withValues(alpha: 0.3)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                          child: Text("SETTLE", style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          letterSpacing: 1.5,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Upcoming Pre-Bookings Section ─────────────────────────────────────────────
class _UpcomingPreBookingsSection extends StatelessWidget {
  final Color cardColor;
  final Color borderColor;
  final List<BoxShadow> shadow;
  final Color textColor;
  final Color subTextColor;

  const _UpcomingPreBookingsSection({
    required this.cardColor,
    required this.borderColor,
    required this.shadow,
    required this.textColor,
    required this.subTextColor,
  });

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
        final hasBookings =
            snapshot.hasData && (snapshot.data?.docs.isNotEmpty ?? false);
        if (!hasBookings) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header with amber accent
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                children: [
                  const Icon(Icons.bookmark_rounded,
                      size: 14, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 6),
                  Text(
                    'UPCOMING PRE-BOOKINGS',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      color: subTextColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            PreBookedOrderCard(
              cardColor: cardColor,
              borderColor: borderColor,
              shadow: shadow,
              textColor: textColor,
              subTextColor: subTextColor,
            ),
            const SizedBox(height: 32),
          ],
        );
      },
    );
  }
}
