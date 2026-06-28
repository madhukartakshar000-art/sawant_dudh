import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'vibodh_customer_detail_screen.dart';

/// Admin screen: lists every customer and, expandable per customer, their
/// active (incoming) orders. Matches the dark "Admin Terminal" styling.
class VibodhCustomersScreen extends StatefulWidget {
  final VoidCallback onOpenDrawer;
  const VibodhCustomersScreen({super.key, required this.onOpenDrawer});

  @override
  State<VibodhCustomersScreen> createState() => _VibodhCustomersScreenState();
}

class _VibodhCustomersScreenState extends State<VibodhCustomersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _search = '';

  // Orders considered "incoming" (not yet fulfilled / not cancelled).
  static const Set<String> _activeStatuses = {
    'PENDING',
    'CONFIRMED',
    'PREBOOKED',
    'PAYMENT_AWAITING',
  };

  static const Color _accent = Color(0xFF3B82F6);

  DateTime? _toDate(dynamic createdAt) {
    if (createdAt is Timestamp) return createdAt.toDate();
    if (createdAt is String) return DateTime.tryParse(createdAt);
    return null;
  }

  int _sortKey(dynamic createdAt) =>
      _toDate(createdAt)?.millisecondsSinceEpoch ?? 0;

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Set of day-keys (yyyy-m-d) on which this customer placed any non-cancelled
  /// order — used to render the 7-day activity strip.
  Set<String> _activityDays(QueryDocumentSnapshot customer, List<QueryDocumentSnapshot> allOrders) {
    final m = customer.data() as Map<String, dynamic>;
    final phone = (m['phone'] ?? '').toString();
    final days = <String>{};
    for (final o in allOrders) {
      final om = o.data() as Map<String, dynamic>;
      if ((om['status'] ?? '').toString() == 'CANCELLED') continue;
      final matches = om['userId'] == customer.id ||
          (phone.isNotEmpty && om['userPhone'] == phone);
      if (!matches) continue;
      final dt = _toDate(om['createdAt']);
      if (dt != null) days.add(_dayKey(dt));
    }
    return days;
  }

  /// A row of 7 boxes (last 7 days, oldest → today) with a tick if the customer
  /// ordered that day, a cross otherwise. Today's box is ringed in accent.
  Widget _weeklyStrip(Set<String> activityDays, Color sub) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S']; // weekday 1..7
    const green = Color(0xFF10B981);
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    final days = List.generate(7, (i) => base.subtract(Duration(days: 6 - i)));

    return Row(
      children: days.map((d) {
        final active = activityDays.contains(_dayKey(d));
        final isToday = _dayKey(d) == _dayKey(base);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  letters[d.weekday - 1],
                  style: GoogleFonts.inter(color: sub, fontSize: 9, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Container(
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? green.withValues(alpha: 0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isToday
                          ? _accent
                          : (active ? green.withValues(alpha: 0.45) : sub.withValues(alpha: 0.3)),
                      width: isToday ? 1.5 : 1,
                    ),
                  ),
                  child: Icon(
                    active ? Iconsax.tick_circle : Iconsax.close_circle,
                    size: 13,
                    color: active ? green : sub.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final card = isDark ? const Color(0xFF1E293B) : Colors.white;
    final ink = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Iconsax.menu_1, color: ink),
          onPressed: widget.onOpenDrawer,
        ),
        title: Text(
          'Customers',
          style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 20, color: ink),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Search ─────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                style: GoogleFonts.inter(color: ink, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Search by name or phone',
                  hintStyle: GoogleFonts.inter(color: sub),
                  prefixIcon: Icon(Iconsax.search_normal, color: sub),
                  filled: true,
                  fillColor: card,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _accent, width: 1.4),
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('users').snapshots(),
                builder: (context, userSnap) {
                  if (userSnap.hasError) {
                    return _centerMsg('Failed to load customers', sub);
                  }
                  if (!userSnap.hasData) {
                    return const Center(child: CircularProgressIndicator(color: _accent));
                  }

                  final customers = userSnap.data!.docs.where((d) {
                    final m = d.data() as Map<String, dynamic>;
                    return (m['role'] ?? 'customer') == 'customer';
                  }).toList();

                  return StreamBuilder<QuerySnapshot>(
                    stream: _firestore.collection('orders').snapshots(),
                    builder: (context, orderSnap) {
                      final allOrders = orderSnap.data?.docs ?? [];
                      final activeOrders = allOrders.where((o) {
                        final m = o.data() as Map<String, dynamic>;
                        return _activeStatuses.contains((m['status'] ?? '').toString());
                      }).toList();

                      List<QueryDocumentSnapshot> ordersFor(QueryDocumentSnapshot c) {
                        final m = c.data() as Map<String, dynamic>;
                        final phone = (m['phone'] ?? '').toString();
                        final list = activeOrders.where((o) {
                          final om = o.data() as Map<String, dynamic>;
                          return om['userId'] == c.id ||
                              (phone.isNotEmpty && om['userPhone'] == phone);
                        }).toList()
                          ..sort((a, b) => _sortKey((b.data() as Map)['createdAt'])
                              .compareTo(_sortKey((a.data() as Map)['createdAt'])));
                        return list;
                      }

                      // Filter by search
                      final q = _search.trim().toLowerCase();
                      final filtered = customers.where((c) {
                        if (q.isEmpty) return true;
                        final m = c.data() as Map<String, dynamic>;
                        final phone = (m['phone'] ?? '').toString().toLowerCase();
                        final name = (m['name'] ?? '').toString().toLowerCase();
                        return phone.contains(q) || name.contains(q);
                      }).toList()
                        // Customers with the most incoming orders first
                        ..sort((a, b) => ordersFor(b).length.compareTo(ordersFor(a).length));

                      if (filtered.isEmpty) {
                        return _centerMsg(
                          q.isEmpty ? 'No customers yet' : 'No customers match "$_search"',
                          sub,
                        );
                      }

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        children: [
                          _summaryBar(customers.length, activeOrders.length, sub, card, border),
                          const SizedBox(height: 12),
                          ...filtered.map((c) => _customerTile(
                                c,
                                ordersFor(c),
                                activityDays: _activityDays(c, allOrders),
                                card: card,
                                ink: ink,
                                sub: sub,
                                border: border,
                              )),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryBar(int customers, int activeOrders, Color sub, Color card, Color border) {
    Widget stat(String value, String label, IconData icon, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(value,
                        style: GoogleFonts.inter(
                            color: color, fontWeight: FontWeight.w900, fontSize: 18)),
                    Text(label,
                        style: GoogleFonts.inter(
                            color: sub, fontWeight: FontWeight.w600, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        );

    return Row(
      children: [
        stat('$customers', 'Customers', Iconsax.people, _accent),
        const SizedBox(width: 12),
        stat('$activeOrders', 'Incoming orders', Iconsax.truck,
            const Color(0xFF10B981)),
      ],
    );
  }

  Widget _customerTile(
    QueryDocumentSnapshot customer,
    List<QueryDocumentSnapshot> orders, {
    required Set<String> activityDays,
    required Color card,
    required Color ink,
    required Color sub,
    required Color border,
  }) {
    final m = customer.data() as Map<String, dynamic>;
    final phone = (m['phone'] ?? '—').toString();
    final name = (m['name'] ?? '').toString();
    final bill = (m['current_bill_total'] as num?)?.toDouble() ?? 0.0;
    final title = name.isNotEmpty ? name : phone;
    final initials = (name.isNotEmpty ? name : phone.replaceAll('+91', ''))
        .trim();
    final avatarText = initials.isNotEmpty
        ? initials.substring(initials.length >= 2 ? initials.length - 2 : 0)
        : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VibodhCustomerDetailScreen(
                customerId: customer.id,
                customerData: m,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: _accent.withValues(alpha: 0.15),
                      child: Text(
                        avatarText.toUpperCase(),
                        style: GoogleFonts.inter(
                            color: _accent, fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.inter(
                                color: ink, fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          if (name.isNotEmpty || bill > 0) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (name.isNotEmpty) ...[
                                  Text(phone, style: GoogleFonts.inter(color: sub, fontSize: 12)),
                                  if (bill > 0)
                                    Text('  •  ', style: GoogleFonts.inter(color: sub, fontSize: 12)),
                                ],
                                if (bill > 0)
                                  Text('₹${bill.toStringAsFixed(0)} due',
                                      style: GoogleFonts.inter(
                                          color: const Color(0xFFF59E0B),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (orders.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: _accent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('${orders.length}',
                            style: GoogleFonts.inter(
                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    const SizedBox(width: 4),
                    Icon(Iconsax.arrow_right_3, color: sub),
                  ],
                ),
                const SizedBox(height: 12),
                _weeklyStrip(activityDays, sub),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _centerMsg(String text, Color color) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: color, fontSize: 14, fontWeight: FontWeight.w500)),
        ),
      );
}
