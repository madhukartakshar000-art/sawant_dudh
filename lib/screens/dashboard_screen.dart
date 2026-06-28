import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:iconsax/iconsax.dart';

import '../widgets/custom_drawer.dart';
import '../widgets/live_order_card.dart';
import '../widgets/repeat_order_card.dart';
import '../widgets/prebooked_order_card.dart';

import '../widgets/banner_map_section.dart';
import '../theme/app_theme.dart';
import '../l10n/app_strings.dart';
import 'profile_screen.dart';


class DashboardScreen extends StatefulWidget {
  /// Lets the home page jump to a sibling tab (1 = Catalog, 2 = Schedule).
  final ValueChanged<int>? onNavigateToTab;

  const DashboardScreen({super.key, this.onNavigateToTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Future<DocumentSnapshot>? _userFuture;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _userFuture =
          FirebaseFirestore.instance.collection('users').doc(uid).get();
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    // Theme-Aware Variables
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = Theme.of(context).colorScheme.surface;
    final textColor = isDark ? AppPalette.darkInk : AppPalette.ink;
    final subTextColor = isDark ? AppPalette.darkInkMuted : AppPalette.inkMuted;
    final borderColor = isDark ? AppPalette.darkBorder : AppPalette.border;
    // Flat aesthetic — cards rely on hairline borders, not elevation.
    const shadow = <BoxShadow>[];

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
                            color: Colors.white.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppPalette.border),
                          ),
                          child: IconButton(
                            icon: const Icon(Iconsax.menu_1,
                                color: AppPalette.ink, size: 22),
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
              child: _buildCustomerContent(context, cardColor, borderColor,
                  shadow, textColor, subTextColor, isDark, strings),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerContent(
      BuildContext context,
      Color cardColor,
      Color borderColor,
      List<BoxShadow> shadow,
      Color textColor,
      Color subTextColor,
      bool isDark,
      AppStrings strings) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // ── GREETING + PROFILE ──────────────────────────────────────────
          _buildGreeting(context, textColor, subTextColor, isDark),
          const SizedBox(height: 18),

          // ── QUICK ACTIONS ───────────────────────────────────────────────
          _buildQuickActions(context, cardColor, borderColor, textColor,
              subTextColor, isDark),
          const SizedBox(height: 28),

          RepeatOrderCard(
            cardColor: cardColor,
            borderColor: borderColor,
            shadow: shadow,
            textColor: textColor,
            subTextColor: subTextColor,
          ),
          const SizedBox(height: 28),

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
          const SizedBox(height: 28),

          // THE TRUST PROTOCOL: LEDGER SETTLEMENT
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError ||
                  !snapshot.hasData ||
                  !snapshot.data!.exists) {
                return const SizedBox.shrink();
              }

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final currentBill = double.tryParse(
                      (data['current_bill_total'] ?? 0.0).toString()) ??
                  0.0;
              final creditLimit =
                  double.tryParse((data['credit_limit'] ?? 0.0).toString()) ??
                      0.0;

              if (creditLimit <= 0) return const SizedBox.shrink();

              final accent = Theme.of(context).colorScheme.primary;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader("LEDGER SETTLEMENT", subTextColor),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20.0),
                    decoration: BoxDecoration(
                      color: isDark
                          ? accent.withValues(alpha: 0.10)
                          : AppPalette.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(
                          color: accent.withValues(alpha: 0.35), width: 1),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("UNSETTLED DUES",
                                style: TextStyle(
                                    fontSize: 10,
                                    color: accent,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w900)),
                            const SizedBox(height: 6),
                            Text("₹${currentBill.toStringAsFixed(0)}",
                                style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                    color: textColor)),
                          ],
                        ),
                        ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                          ),
                          child: const Text("Settle"),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Greeting header (name + profile avatar) ───────────────────────────────
  Widget _buildGreeting(
      BuildContext context, Color textColor, Color subTextColor, bool isDark) {
    final accent = Theme.of(context).colorScheme.primary;
    return FutureBuilder<DocumentSnapshot>(
      future: _userFuture,
      builder: (context, snapshot) {
        String name = 'Welcome';
        String imageUrl = '';
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final full = (data['full_name'] ?? '').toString().trim();
          if (full.isNotEmpty) name = full.split(' ').first;
          imageUrl = (data['profile_image_url'] ?? '').toString();
        }

        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_greeting()} 👋',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: subTextColor)),
                  const SizedBox(height: 2),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: textColor)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.5)),
                ),
                child: CircleAvatar(
                  backgroundColor: isDark
                      ? accent.withValues(alpha: 0.15)
                      : AppPalette.primarySoft,
                  backgroundImage:
                      imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
                  child: imageUrl.isEmpty
                      ? Icon(Iconsax.user, color: accent, size: 22)
                      : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Quick actions row ─────────────────────────────────────────────────────
  Widget _buildQuickActions(BuildContext context, Color cardColor,
      Color borderColor, Color textColor, Color subTextColor, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _actionCard(
            context,
            icon: Iconsax.shop,
            label: 'Order Now',
            sub: 'Fresh milk & more',
            cardColor: cardColor,
            borderColor: borderColor,
            textColor: textColor,
            subTextColor: subTextColor,
            isDark: isDark,
            onTap: () => widget.onNavigateToTab?.call(1),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _actionCard(
            context,
            icon: Iconsax.calendar,
            label: 'Schedule',
            sub: 'Plan ahead',
            cardColor: cardColor,
            borderColor: borderColor,
            textColor: textColor,
            subTextColor: subTextColor,
            isDark: isDark,
            onTap: () => widget.onNavigateToTab?.call(2),
          ),
        ),
      ],
    );
  }

  Widget _actionCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String sub,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color subTextColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final accent = Theme.of(context).colorScheme.primary;
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: borderColor, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? accent.withValues(alpha: 0.15)
                      : AppPalette.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(height: 12),
              Text(label,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textColor)),
              const SizedBox(height: 2),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: subTextColor)),
            ],
          ),
        ),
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
                  const Icon(Iconsax.calendar_tick5,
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
            const SizedBox(height: 28),
          ],
        );
      },
    );
  }
}
