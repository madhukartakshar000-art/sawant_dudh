import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

/// Full detail view for a single customer: profile, stats, a month calendar
/// marking the days they ordered, and the orders for the selected day.
class VibodhCustomerDetailScreen extends StatefulWidget {
  final String customerId;
  final Map<String, dynamic> customerData;

  const VibodhCustomerDetailScreen({
    super.key,
    required this.customerId,
    required this.customerData,
  });

  @override
  State<VibodhCustomerDetailScreen> createState() => _VibodhCustomerDetailScreenState();
}

class _VibodhCustomerDetailScreenState extends State<VibodhCustomerDetailScreen> {
  static const Color _accent = Color(0xFF3B82F6);
  static const Color _green = Color(0xFF10B981);

  static const Set<String> _activeStatuses = {
    'PENDING',
    'CONFIRMED',
    'PREBOOKED',
    'PAYMENT_AWAITING',
  };

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // ── helpers ────────────────────────────────────────────────────────────────
  DateTime? _toDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  Color _statusColor(String s) {
    switch (s) {
      case 'CONFIRMED':
        return _green;
      case 'PREBOOKED':
        return const Color(0xFF8B5CF6);
      case 'PAYMENT_AWAITING':
        return const Color(0xFFF59E0B);
      case 'CANCELLED':
        return const Color(0xFFEF4444);
      default:
        return _accent;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'PAYMENT_AWAITING':
        return 'AWAITING PAYMENT';
      case 'PREBOOKED':
        return 'PRE-BOOKED';
      default:
        return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final card = isDark ? const Color(0xFF1E293B) : Colors.white;
    final ink = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);

    final m = widget.customerData;
    final phone = (m['phone'] ?? '—').toString();
    final name = (m['name'] ?? '').toString();
    final title = name.isNotEmpty ? name : phone;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: ink),
        title: Text(
          title,
          style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 18, color: ink),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Stream all orders and match client-side by userId OR phone, so the
        // counts stay consistent with the customer list. (For very large order
        // volumes this should become a userId-indexed query.)
        stream: FirebaseFirestore.instance.collection('orders').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Text('Failed to load orders',
                  style: GoogleFonts.inter(color: sub)),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: _accent));
          }

          final orders = snap.data!.docs.where((o) {
            final om = o.data() as Map<String, dynamic>;
            return om['userId'] == widget.customerId ||
                (phone != '—' && om['userPhone'] == phone);
          }).toList()
            ..sort((a, b) {
              final ad = _toDate((a.data() as Map)['createdAt'])?.millisecondsSinceEpoch ?? 0;
              final bd = _toDate((b.data() as Map)['createdAt'])?.millisecondsSinceEpoch ?? 0;
              return bd.compareTo(ad);
            });

          // Group by day for the calendar.
          final ordersByDay = <String, List<QueryDocumentSnapshot>>{};
          for (final o in orders) {
            final om = o.data() as Map<String, dynamic>;
            if ((om['status'] ?? '').toString() == 'CANCELLED') continue;
            final dt = _toDate(om['createdAt']);
            if (dt != null) {
              ordersByDay.putIfAbsent(_dayKey(dt), () => []).add(o);
            }
          }

          final activeCount = orders
              .where((o) => _activeStatuses.contains(((o.data() as Map)['status'] ?? '').toString()))
              .length;
          final totalSpent = orders.fold<double>(0, (running, o) {
            final om = o.data() as Map<String, dynamic>;
            if ((om['status'] ?? '').toString() == 'CANCELLED') return running;
            return running + ((om['totalAmount'] as num?)?.toDouble() ?? 0);
          });

          // Orders to list below the calendar.
          final visibleOrders = _selectedDay == null
              ? orders
              : (ordersByDay[_dayKey(_selectedDay!)] ?? const []);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              _profileCard(m, title, phone, name, card, ink, sub, border),
              const SizedBox(height: 14),
              _statsRow(orders.length, activeCount, totalSpent,
                  (m['current_bill_total'] as num?)?.toDouble() ?? 0, card, sub, border),
              const SizedBox(height: 14),
              _calendarCard(ordersByDay, card, ink, sub, border),
              const SizedBox(height: 18),
              _ordersHeader(visibleOrders.length, ink, sub),
              const SizedBox(height: 10),
              if (visibleOrders.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      _selectedDay == null
                          ? 'No orders yet'
                          : 'No orders on ${DateFormat('d MMM').format(_selectedDay!)}',
                      style: GoogleFonts.inter(color: sub, fontSize: 13),
                    ),
                  ),
                )
              else
                ...visibleOrders.map((o) => _orderCard(o, card, ink, sub, border)),
            ],
          );
        },
      ),
    );
  }

  // ── Profile header ──────────────────────────────────────────────────────────
  Widget _profileCard(Map<String, dynamic> m, String title, String phone, String name,
      Color card, Color ink, Color sub, Color border) {
    final role = (m['role'] ?? 'customer').toString();
    final creditLimit = (m['credit_limit'] as num?)?.toDouble() ?? 0;
    final since = _toDate(m['createdAt']);
    final initials = (name.isNotEmpty ? name : phone.replaceAll('+91', '')).trim();
    final avatar = initials.isNotEmpty
        ? initials.substring(initials.length >= 2 ? initials.length - 2 : 0).toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: _accent.withValues(alpha: 0.15),
            child: Text(avatar,
                style: GoogleFonts.inter(color: _accent, fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.inter(color: ink, fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(height: 2),
                Text(phone, style: GoogleFonts.inter(color: sub, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _pill(role.toUpperCase(), _accent),
                    if (since != null)
                      _pill('Since ${DateFormat('MMM yyyy').format(since)}', sub),
                    if (creditLimit > 0)
                      _pill('Credit ₹${creditLimit.toStringAsFixed(0)}', const Color(0xFF8B5CF6)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w700, fontSize: 10.5)),
      );

  // ── Stats ─────────────────────────────────────────────────────────────────
  Widget _statsRow(int total, int active, double spent, double dues, Color card, Color sub,
      Color border) {
    Widget box(String value, String label, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                Text(value,
                    style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w900, fontSize: 17)),
                const SizedBox(height: 2),
                Text(label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: sub, fontWeight: FontWeight.w600, fontSize: 10.5)),
              ],
            ),
          ),
        );

    return Row(
      children: [
        box('$total', 'Total\norders', _accent),
        const SizedBox(width: 10),
        box('$active', 'Incoming', _green),
        const SizedBox(width: 10),
        box('₹${spent.toStringAsFixed(0)}', 'Spent', Colors.white70),
        const SizedBox(width: 10),
        box('₹${dues.toStringAsFixed(0)}', 'Dues', const Color(0xFFF59E0B)),
      ],
    );
  }

  // ── Calendar ────────────────────────────────────────────────────────────────
  Widget _calendarCard(Map<String, List<QueryDocumentSnapshot>> ordersByDay, Color card,
      Color ink, Color sub, Color border) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: TableCalendar(
        firstDay: DateTime.now().subtract(const Duration(days: 365)),
        lastDay: DateTime.now().add(const Duration(days: 365)),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => _selectedDay != null && isSameDay(_selectedDay, day),
        eventLoader: (day) => ordersByDay[_dayKey(day)] ?? const [],
        calendarFormat: CalendarFormat.month,
        startingDayOfWeek: StartingDayOfWeek.monday,
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            // Tapping the already-selected day clears the filter.
            if (_selectedDay != null && isSameDay(_selectedDay, selectedDay)) {
              _selectedDay = null;
            } else {
              _selectedDay = selectedDay;
            }
            _focusedDay = focusedDay;
          });
        },
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: GoogleFonts.inter(color: ink, fontWeight: FontWeight.w800, fontSize: 15),
          leftChevronIcon: Icon(Iconsax.arrow_left_2, color: sub),
          rightChevronIcon: Icon(Iconsax.arrow_right_3, color: sub),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: GoogleFonts.inter(color: sub, fontWeight: FontWeight.w700, fontSize: 11),
          weekendStyle: GoogleFonts.inter(color: sub, fontWeight: FontWeight.w700, fontSize: 11),
        ),
        calendarStyle: CalendarStyle(
          isTodayHighlighted: true,
          todayDecoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.22),
            shape: BoxShape.circle,
          ),
          todayTextStyle: const TextStyle(color: _accent, fontWeight: FontWeight.bold),
          selectedDecoration: const BoxDecoration(color: _accent, shape: BoxShape.circle),
          selectedTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          defaultTextStyle: GoogleFonts.inter(color: ink, fontSize: 13),
          weekendTextStyle: GoogleFonts.inter(color: ink, fontSize: 13),
          outsideTextStyle: GoogleFonts.inter(color: sub.withValues(alpha: 0.4), fontSize: 13),
          markerDecoration: const BoxDecoration(color: _green, shape: BoxShape.circle),
          markersMaxCount: 3,
          markerSize: 5,
          markersAlignment: Alignment.bottomCenter,
        ),
      ),
    );
  }

  // ── Orders list ─────────────────────────────────────────────────────────────
  Widget _ordersHeader(int count, Color ink, Color sub) {
    final label = _selectedDay == null
        ? 'All orders'
        : 'Orders on ${DateFormat('d MMM yyyy').format(_selectedDay!)}';
    return Row(
      children: [
        Text(label,
            style: GoogleFonts.inter(color: ink, fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(width: 8),
        Text('($count)', style: GoogleFonts.inter(color: sub, fontWeight: FontWeight.w600, fontSize: 13)),
        const Spacer(),
        if (_selectedDay != null)
          TextButton(
            onPressed: () => setState(() => _selectedDay = null),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text('Show all',
                style: GoogleFonts.inter(color: _accent, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
      ],
    );
  }

  Widget _orderCard(
      QueryDocumentSnapshot order, Color card, Color ink, Color sub, Color border) {
    final m = order.data() as Map<String, dynamic>;
    final status = (m['status'] ?? 'PENDING').toString();
    final orderId = (m['orderId'] ?? order.id).toString();
    final total = (m['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final items = (m['items'] as List?) ?? [];
    final created = _toDate(m['createdAt']);
    final statusColor = _statusColor(status);

    final itemLines = items
        .map((e) => e is Map
            ? '${e['name'] ?? ''}  ×${(e['quantity'] ?? '').toString()}'.trim()
            : '')
        .where((s) => s.isNotEmpty)
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(_statusLabel(status),
                    style: GoogleFonts.inter(
                        color: statusColor, fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: 0.5)),
              ),
              const SizedBox(width: 8),
              Text('#$orderId',
                  style: GoogleFonts.inter(color: sub, fontWeight: FontWeight.w600, fontSize: 11)),
              const Spacer(),
              Text('₹${total.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(color: ink, fontWeight: FontWeight.w900, fontSize: 16)),
            ],
          ),
          if (itemLines.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...itemLines.map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(l, style: GoogleFonts.inter(color: ink.withValues(alpha: 0.85), fontSize: 12.5)),
                )),
          ],
          if (created != null) ...[
            const SizedBox(height: 6),
            Text(DateFormat('d MMM yyyy, h:mm a').format(created),
                style: GoogleFonts.inter(color: sub, fontSize: 11)),
          ],
        ],
      ),
    );
  }
}
