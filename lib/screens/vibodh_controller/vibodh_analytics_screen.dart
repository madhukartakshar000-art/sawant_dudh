import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class VibodhAnalyticsScreen extends StatefulWidget {
  final VoidCallback onOpenDrawer;
  const VibodhAnalyticsScreen({super.key, required this.onOpenDrawer});

  @override
  State<VibodhAnalyticsScreen> createState() => _VibodhAnalyticsScreenState();
}

class _VibodhAnalyticsScreenState extends State<VibodhAnalyticsScreen> {
  bool _isMonthly = false;
  bool _milkOnly = false;
  
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text('Business Analytics', style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1),
          onPressed: widget.onOpenDrawer,
        ),
      ),
      body: Column(
        children: [
          _buildFilters(isDark, cardColor),
          _buildCalendarSection(isDark, cardColor),
          Expanded(
            child: _buildDataDashboard(isDark, cardColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(bool isDark, Color cardColor) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _isMonthly = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !_isMonthly ? Colors.blue.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(child: Text('DAILY', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: !_isMonthly ? Colors.blue : Colors.grey))),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _isMonthly = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _isMonthly ? Colors.blue.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(child: Text('MONTHLY', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: _isMonthly ? Colors.blue : Colors.grey))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: () => setState(() => _milkOnly = !_milkOnly),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _milkOnly ? Colors.orange.withValues(alpha: 0.1) : cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _milkOnly ? Colors.orange : Colors.transparent),
              ),
              child: Row(
                children: [
                  Icon(Icons.water_drop, size: 16, color: _milkOnly ? Colors.orange : Colors.grey),
                  const SizedBox(width: 8),
                  Text('MILK ONLY', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: _milkOnly ? Colors.orange : Colors.grey)),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCalendarSection(bool isDark, Color cardColor) {
    if (_isMonthly) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Iconsax.arrow_left_2),
              onPressed: () => setState(() => _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1)),
            ),
            Text(
              DateFormat('MMMM yyyy').format(_selectedDate),
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            IconButton(
              icon: const Icon(Iconsax.arrow_right_3),
              onPressed: () => setState(() => _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1)),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 10, 16),
        lastDay: DateTime.utc(2030, 3, 14),
        focusedDay: _focusedDate,
        calendarFormat: CalendarFormat.week,
        selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDate = selectedDay;
            _focusedDate = focusedDay;
          });
        },
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
        ),
        calendarStyle: CalendarStyle(
          selectedDecoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
          todayDecoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.3), shape: BoxShape.circle),
        ),
      ),
    );
  }

  Widget _buildDataDashboard(bool isDark, Color cardColor) {
    DateTime start;
    DateTime end;

    if (_isMonthly) {
      start = DateTime(_selectedDate.year, _selectedDate.month, 1);
      end = DateTime(_selectedDate.year, _selectedDate.month + 1, 0, 23, 59, 59);
    } else {
      start = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
      end = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, 23, 59, 59);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('createdAt', isGreaterThanOrEqualTo: start)
          .where('createdAt', isLessThanOrEqualTo: end)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text("Error loading data.", style: TextStyle(color: Colors.red)));
        }

        final docs = snapshot.data?.docs ?? [];
        
        // Filter out non-delivered/paid if necessary, but POS orders are typically DELIVERED
        final validOrders = docs.where((doc) {
          final status = (doc.data() as Map<String, dynamic>)['status'] ?? '';
          return status == 'DELIVERED' || status == 'PAID' || status == 'COMPLETED';
        }).toList();

        double totalRevenue = 0;
        int totalOrders = validOrders.length;
        double totalMilkLiters = 0;
        Map<String, double> itemSales = {};

        for (var doc in validOrders) {
          final data = doc.data() as Map<String, dynamic>;
          final items = List<Map<String, dynamic>>.from(data['items'] ?? []);

          for (var item in items) {
            String name = (item['name'] ?? '').toString();
            double qty = (item['quantity'] ?? 0.0).toDouble();
            double price = (item['price'] ?? 0.0).toDouble();
            double itemTotal = qty * price;

            bool isMilk = name.toLowerCase().contains('milk');

            if (_milkOnly && !isMilk) continue;

            totalRevenue += itemTotal;
            itemSales[name] = (itemSales[name] ?? 0.0) + itemTotal;

            if (isMilk) {
              totalMilkLiters += qty; // Assuming quantity for milk is in Liters
            }
          }
        }

        final topItem = itemSales.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(child: _buildStatCard("REVENUE", "₹${totalRevenue.toStringAsFixed(0)}", Iconsax.wallet_money, Colors.green, cardColor)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard("ORDERS", "$totalOrders", Iconsax.receipt_2, Colors.blue, cardColor)),
              ],
            ),
            const SizedBox(height: 12),
            if (!_milkOnly || totalMilkLiters > 0)
              Row(
                children: [
                  Expanded(child: _buildStatCard("MILK VOLUME", "${totalMilkLiters.toStringAsFixed(1)} L", Icons.water_drop, Colors.orange, cardColor)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      "TOP SELLING", 
                      topItem.isNotEmpty ? topItem.first.key : "N/A", 
                      Iconsax.star1,
                      Colors.purple,
                      cardColor,
                      subtitle: topItem.isNotEmpty ? "₹${topItem.first.value.toStringAsFixed(0)}" : null
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, Color cardColor, {String? subtitle}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 10, color: Colors.grey, letterSpacing: 1.0),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 22),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.green)),
          ]
        ],
      ),
    );
  }
}
