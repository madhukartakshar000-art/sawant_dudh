import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'qr_scanner_overlay.dart';
import '../../utils/haptic_helper.dart';
import 'vibodh_pos_screen.dart';

class VibodhOpsScreen extends StatefulWidget {
  final VoidCallback onOpenDrawer;
  const VibodhOpsScreen({super.key, required this.onOpenDrawer});

  @override
  State<VibodhOpsScreen> createState() => _VibodhOpsScreenState();
}

class _VibodhOpsScreenState extends State<VibodhOpsScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openScanner() {
    HapticHelper.light();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const QRScannerOverlay(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Operations',
          style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 20),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, size: 24),
          onPressed: widget.onOpenDrawer,
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF3B82F6),
          labelColor: const Color(0xFF3B82F6),
          unselectedLabelColor:
              isDark ? Colors.white38 : Colors.black38,
          labelStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: "Today's Orders"),
            Tab(text: 'Pre-Bookings'),
            Tab(text: 'Awaiting Payment'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _TodayOrdersTab(
            firestore: _firestore,
            isDark: isDark,
            onOpenScanner: _openScanner,
          ),
          _PreBookingsTab(
            firestore: _firestore,
            isDark: isDark,
          ),
          _AwaitingPaymentTab(
            firestore: _firestore,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB 1: TODAY'S ORDERS (original content, refactored)
// ─────────────────────────────────────────────────────────────────────────────
class _TodayOrdersTab extends StatelessWidget {
  final FirebaseFirestore firestore;
  final bool isDark;
  final VoidCallback onOpenScanner;

  const _TodayOrdersTab({
    required this.firestore,
    required this.isDark,
    required this.onOpenScanner,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _buildPickupOperationsBlock(context, isDark),
          _buildLiveIntakeControls(context, isDark),
          Padding(
            padding: const EdgeInsets.only(
                left: 24.0, right: 24.0, top: 24.0, bottom: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Upcoming Orders",
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
                _buildStatIndicator(),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: firestore
                  .collection('orders')
                  .where('status', isEqualTo: 'PENDING')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Text("Error: ${snapshot.error}",
                          style: const TextStyle(fontSize: 14)));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final orders = snapshot.data?.docs.toList() ?? [];
                orders.sort((a, b) {
                  final tA = (a.data() as Map<String, dynamic>)['createdAt']
                      as Timestamp?;
                  final tB = (b.data() as Map<String, dynamic>)['createdAt']
                      as Timestamp?;
                  if (tA == null || tB == null) return 0;
                  return tA.compareTo(tB);
                });

                if (orders.isEmpty) return _buildEmptyState(isDark);

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 8),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final doc = orders[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildOrderCard(doc.id, data, isDark);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickupOperationsBlock(BuildContext context, bool isDark) {
    return StreamBuilder<DocumentSnapshot>(
      stream: firestore.collection('metadata').doc('shop').snapshots(),
      builder: (context, snapshot) {
        bool isOpen = false;
        if (snapshot.hasData && snapshot.data!.exists) {
          isOpen = (snapshot.data!.data() as Map<String, dynamic>)['is_open'] ??
              false;
        }

        return Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isOpen
                  ? const Color(0xFF22C55E).withValues(alpha: 0.3)
                  : (isDark ? Colors.white10 : Colors.black12),
              width: isOpen ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isOpen
                    ? const Color(0xFF22C55E).withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.02),
                blurRadius: 20,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Operations",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white38 : Colors.black38,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isOpen
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isOpen ? "Accepting Scans" : "Halted",
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: isOpen
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Switch.adaptive(
                value: isOpen,
                activeThumbColor: const Color(0xFF22C55E),
                inactiveTrackColor:
                    const Color(0xFFEF4444).withValues(alpha: 0.3),
                onChanged: (val) async {
                  HapticHelper.light();
                  await firestore
                      .collection('metadata')
                      .doc('shop')
                      .set({'is_open': val}, SetOptions(merge: true));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLiveIntakeControls(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: InkWell(
              onTap: onOpenScanner,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.qr_code_scanner_rounded,
                        color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      "ORDER PICKUP",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: InkWell(
              onTap: () {
                HapticHelper.light();
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const VibodhPosScreen()));
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF059669).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.point_of_sale_rounded,
                        color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      "QUICK BILLING",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        "LIVE",
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w900,
          fontSize: 10,
          color: Colors.orange,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.done_all_rounded,
              size: 64, color: isDark ? Colors.white10 : Colors.black12),
          const SizedBox(height: 16),
          Text(
            "Queue Cleared",
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white38 : Colors.black26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(
      String docId, Map<String, dynamic> data, bool isDark) {
    final items =
        List<Map<String, dynamic>>.from(data['items'] ?? []);
    final orderId = data['orderId'] ?? '---';
    final time =
        (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final formattedTime =
        "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "#$orderId",
                style: GoogleFonts.jetBrainsMono(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: isDark ? Colors.blue.shade300 : const Color(0xFF2563EB),
                ),
              ),
              Text(
                formattedTime,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Text(
                      "${item['quantity']}x ",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                    Text(
                      item['name'] ?? '',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB 2: PRE-BOOKINGS (admin confirm / reject)
// ─────────────────────────────────────────────────────────────────────────────
class _PreBookingsTab extends StatelessWidget {
  final FirebaseFirestore firestore;
  final bool isDark;

  const _PreBookingsTab({required this.firestore, required this.isDark});

  Future<void> _confirmBooking(BuildContext context, String docId) async {
    await firestore.collection('orders').doc(docId).update({
      'status': 'CONFIRMED',
      'confirmedAt': FieldValue.serverTimestamp(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✓ Pre-booking confirmed!',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _rejectBooking(BuildContext context, String docId, String orderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1F2937) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Reject #$orderId?',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0F172A))),
        content: Text(
            'This will cancel the pre-booking. The customer will be notified.',
            style: TextStyle(
                color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Go Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Reject Booking',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await firestore.collection('orders').doc(docId).update({
        'status': 'CANCELLED',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': 'admin',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: firestore
          .collection('orders')
          .where('status', whereIn: ['PREBOOKED', 'CONFIRMED'])
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final docs = snapshot.data?.docs ?? [];

        // Sort by deliveryDate ascending, then by createdAt
        final sorted = [...docs];
        sorted.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aDate = aData['deliveryDate'] ?? '';
          final bDate = bData['deliveryDate'] ?? '';
          final dateCmp = aDate.compareTo(bDate);
          if (dateCmp != 0) return dateCmp;
          final aTime = aData['createdAt'] as Timestamp?;
          final bTime = bData['createdAt'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return aTime.compareTo(bTime);
        });

        if (sorted.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bookmark_border_rounded,
                    size: 64,
                    color: isDark ? Colors.white10 : Colors.black12),
                const SizedBox(height: 16),
                Text(
                  'No Pre-Bookings',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white38 : Colors.black26,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Customer pre-orders will appear here',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: isDark ? Colors.white24 : Colors.black26,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: sorted.length,
          itemBuilder: (context, index) {
            final doc = sorted[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildPreBookCard(context, doc.id, data);
          },
        );
      },
    );
  }

  Widget _buildPreBookCard(
      BuildContext context, String docId, Map<String, dynamic> data) {
    final orderId = data['orderId'] ?? '---';
    final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
    final status = data['status'] ?? 'PREBOOKED';
    final deliveryDate = data['deliveryDate'] ?? 'TBD';
    final pickupTime = data['pickupTime'] ?? '';
    final totalAmount = data['totalAmount'] ?? 0;
    final paymentMethod = data['paymentMethod'] ?? 'counter';
    final userPhone = data['userPhone'] ?? 'Unknown';
    final isConfirmed = status == 'CONFIRMED';

    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final bookedAtStr = createdAt != null
        ? '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}'
        : '—';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isConfirmed
              ? const Color(0xFF10B981).withValues(alpha: 0.4)
              : const Color(0xFFF59E0B).withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status header
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: (isConfirmed
                      ? const Color(0xFF10B981)
                      : const Color(0xFFF59E0B))
                  .withValues(alpha: 0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Icon(
                  isConfirmed
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,
                  size: 14,
                  color: isConfirmed
                      ? const Color(0xFF10B981)
                      : const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 6),
                Text(
                  isConfirmed ? 'CONFIRMED' : 'AWAITING CONFIRMATION',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: isConfirmed
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF59E0B),
                  ),
                ),
                const Spacer(),
                Text(
                  'Booked: $bookedAtStr',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: isDark ? Colors.white30 : Colors.black26,
                  ),
                ),
              ],
            ),
          ),

          // Order body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '#$orderId',
                      style: GoogleFonts.jetBrainsMono(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: isDark
                            ? Colors.blue.shade300
                            : const Color(0xFF2563EB),
                      ),
                    ),
                    Text(
                      '₹${totalAmount.toString()}',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: isDark
                            ? Colors.white
                            : const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Delivery date + slot
                Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 13,
                        color: isDark ? Colors.white54 : Colors.black45),
                    const SizedBox(width: 6),
                    Text(
                      '$deliveryDate${pickupTime.isNotEmpty ? '  @  $pickupTime' : ''}',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isDark ? Colors.white70 : const Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Customer phone
                Row(
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 13,
                        color: isDark ? Colors.white38 : Colors.black38),
                    const SizedBox(width: 6),
                    Text(
                      userPhone,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      paymentMethod == 'counter'
                          ? Icons.storefront_outlined
                          : Icons.account_balance_wallet_outlined,
                      size: 13,
                      color: paymentMethod == 'counter'
                          ? Colors.orange
                          : const Color(0xFF10B981),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      paymentMethod == 'counter'
                          ? 'Pay at Counter'
                          : 'Paid via UPI',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: paymentMethod == 'counter'
                            ? Colors.orange
                            : const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Items
                ...items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        children: [
                          Text(
                            '${item['quantity']}x ',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              item['name'] ?? '',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color:
                                    isDark ? Colors.white54 : Colors.black54,
                              ),
                            ),
                          ),
                          Text(
                            '₹${((item['price'] as num? ?? 0) * (item['quantity'] as num? ?? 0)).toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                          ),
                        ],
                      ),
                    )),

                const SizedBox(height: 14),

                // Action buttons
                if (!isConfirmed)
                  Row(
                    children: [
                      // Reject
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              _rejectBooking(context, docId, orderId),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            'Reject',
                            style: GoogleFonts.inter(
                              color: Colors.red,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Confirm
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () =>
                              _confirmBooking(context, docId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_rounded,
                                  size: 16, color: Colors.white),
                              const SizedBox(width: 6),
                              Text(
                                'Confirm Booking',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  // Already confirmed — show cancel option
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _rejectBooking(context, docId, orderId),
                      icon: const Icon(Icons.cancel_outlined,
                          size: 16, color: Colors.red),
                      label: Text(
                        'Cancel Booking',
                        style: GoogleFonts.inter(
                            color: Colors.red, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: Colors.red.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────────────────────
// TAB 3: AWAITING PAYMENT
// ─────────────────────────────────────────────────────────────────────────────
class _AwaitingPaymentTab extends StatelessWidget {
  final FirebaseFirestore firestore;
  final bool isDark;

  const _AwaitingPaymentTab({
    required this.firestore,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final card = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return StreamBuilder<QuerySnapshot>(
      stream: firestore
          .collection('orders')
          .where('status', isEqualTo: 'PAYMENT_AWAITING')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_outline_rounded,
                      color: Color(0xFF10B981), size: 44),
                ),
                const SizedBox(height: 16),
                Text('No pending payments',
                    style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
                const SizedBox(height: 6),
                Text('All payments confirmed.',
                    style: TextStyle(color: subColor, fontSize: 13)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final data = doc.data() as Map<String, dynamic>;
            final orderId = data['orderId'] ?? doc.id;
            final amount = (data['totalAmount'] as num?)?.toDouble() ?? 0;
            final upiId = data['upiId'] as String? ?? '';
            final phone = data['userPhone'] as String? ?? '';
            final createdAt = data['createdAt'] as Timestamp?;
            final timeStr = createdAt != null ? _fmt(createdAt.toDate()) : 'Just now';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                    blurRadius: 12, offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.hourglass_top_rounded, color: Color(0xFFF59E0B), size: 12),
                              SizedBox(width: 4),
                              Text('AWAITING PAYMENT',
                                  style: TextStyle(color: Color(0xFFF59E0B), fontSize: 10, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(timeStr, style: TextStyle(color: subColor, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(orderId, style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 16)),
                              if (phone.isNotEmpty)
                                Text(phone, style: TextStyle(color: subColor, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text('₹${amount.toStringAsFixed(0)}',
                            style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 24)),
                      ],
                    ),
                    if (upiId.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.account_balance_wallet_rounded, color: subColor, size: 13),
                          const SizedBox(width: 6),
                          Flexible(child: Text('UPI: $upiId', style: TextStyle(color: subColor, fontSize: 12, fontWeight: FontWeight.w500))),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _confirm(context, doc.id, orderId),
                        icon: const Icon(Icons.check_circle_rounded, size: 18, color: Colors.white),
                        label: const Text('Confirm Payment Received',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _cancel(context, doc.id, orderId),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.red.withValues(alpha: 0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        child: const Text('Cancel Order',
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirm(BuildContext ctx, String docId, String orderId) async {
    try {
      await FirebaseFirestore.instance.collection('orders').doc(docId).update({'status': 'PENDING'});
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
          content: Text('Payment confirmed for $orderId'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _cancel(BuildContext ctx, String docId, String orderId) async {
    final ok = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: Text('Cancel $orderId because payment was not received?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await FirebaseFirestore.instance.collection('orders').doc(docId).update({'status': 'CANCELLED'});
    } catch (e) {
      if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  String _fmt(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : dt.hour == 0 ? 12 : dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m ${dt.hour >= 12 ? "PM" : "AM"}';
  }
}
