import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'catalog_screen.dart';
import '../l10n/app_strings.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();

  Map<String, List<Map<String, dynamic>>> _ordersByDate = {};
  List<String> _pausedDates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCalendarData();
  }

  String _formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  void _fetchCalendarData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Listen to user doc for paused dates
    FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((userDoc) {
          if (userDoc.exists && mounted) {
            final data = userDoc.data() as Map<String, dynamic>;
            setState(() {
              _pausedDates = List<String>.from(data['paused_dates'] ?? []);
            });
          }
        });

    // Listen to orders
    FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((querySnapshot) {
          if (!mounted) return;
          final newOrdersByDate = <String, List<Map<String, dynamic>>>{};

          for (var doc in querySnapshot.docs) {
            final data = doc.data();
            data['docId'] = doc.id;

            // Use deliveryDate if present, else fallback to createdAt
            String dateStr = '';
            if (data.containsKey('deliveryDate') &&
                data['deliveryDate'] != null) {
              dateStr = data['deliveryDate'];
            } else if (data['createdAt'] != null) {
              final timestamp = data['createdAt'] as Timestamp;
              dateStr = _formatDate(timestamp.toDate());
            }

            if (dateStr.isNotEmpty) {
              if (newOrdersByDate[dateStr] == null) {
                newOrdersByDate[dateStr] = [];
              }
              newOrdersByDate[dateStr]!.add(data);
            }
          }

          setState(() {
            _ordersByDate = newOrdersByDate;
            _isLoading = false;
          });
        });
  }

  Future<void> _togglePauseDate(String dateStr) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    if (_pausedDates.contains(dateStr)) {
      await docRef.update({
        'paused_dates': FieldValue.arrayRemove([dateStr]),
      });
    } else {
      await docRef.update({
        'paused_dates': FieldValue.arrayUnion([dateStr]),
      });
    }
  }

  Widget _buildMarker(Color color) {
    return Container(
      width: 6,
      height: 6,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final subTextColor = isDark
        ? const Color(0xFF8A8D93)
        : const Color(0xFF6B7280);
    final cardColor = isDark ? const Color(0xFF1F2833) : Colors.white;

    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Text(
          strings.scheduleTitle,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w800),
        ),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            )
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: isDark
                        ? []
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: TableCalendar(
                    firstDay: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDay: DateTime.now().add(const Duration(days: 365)),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    calendarFormat: CalendarFormat.month,
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      leftChevronIcon: Icon(
                        Icons.chevron_left,
                        color: textColor,
                      ),
                      rightChevronIcon: Icon(
                        Icons.chevron_right,
                        color: textColor,
                      ),
                    ),
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      todayTextStyle: const TextStyle(
                        color: Color(0xFF2563EB),
                        fontWeight: FontWeight.bold,
                      ),
                      selectedDecoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                      defaultTextStyle: TextStyle(color: textColor),
                      weekendTextStyle: TextStyle(color: subTextColor),
                      outsideTextStyle: TextStyle(
                        color: subTextColor.withValues(alpha: 0.5),
                      ),
                    ),
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, date, events) {
                        final dateStr = _formatDate(date);
                        final isPaused = _pausedDates.contains(dateStr);
                        final hasOrders =
                            _ordersByDate.containsKey(dateStr) &&
                            _ordersByDate[dateStr]!.isNotEmpty;

                        final isPast = date.isBefore(
                          DateTime.now().subtract(const Duration(days: 1)),
                        );

                        List<Widget> markers = [];
                        if (isPaused) {
                          markers.add(_buildMarker(Colors.red));
                        } else if (hasOrders) {
                          int orderCount = _ordersByDate[dateStr]!.length;
                          int displayCount = orderCount > 4 ? 4 : orderCount;
                          for (int i = 0; i < displayCount; i++) {
                            markers.add(
                              _buildMarker(
                                isPast ? Colors.green : const Color(0xFF2563EB),
                              ),
                            );
                          }
                        }

                        if (markers.isNotEmpty) {
                          return Positioned(
                            bottom: 6,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: markers,
                            ),
                          );
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _buildDateDetails(
                    textColor,
                    subTextColor,
                    cardColor,
                    isDark,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildDateDetails(
    Color textColor,
    Color subTextColor,
    Color cardColor,
    bool isDark,
  ) {
    if (_selectedDay == null) return const SizedBox.shrink();

    final dateStr = _formatDate(_selectedDay!);
    final isPaused = _pausedDates.contains(dateStr);
    final orders = _ordersByDate[dateStr] ?? [];

    // Normalize today to start of day for accurate comparison
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDateMidnight = DateTime(
      _selectedDay!.year,
      _selectedDay!.month,
      _selectedDay!.day,
    );
    final isPast = selectedDateMidnight.isBefore(today);

    String statusText = "";
    Color statusColor = subTextColor;

    final strings = AppStrings.of(context);

    if (isPaused) {
      statusText = "Pickup Paused";
      statusColor = Colors.red;
    } else if (orders.isNotEmpty) {
      statusText = isPast ? strings.delivered : strings.scheduled;
      statusColor = isPast ? Colors.green : const Color(0xFF2563EB);
    } else {
      statusText = strings.noPauseInfo;
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEEE, MMM d').format(_selectedDay!),
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusText.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (!isPast)
                Switch(
                  value: !isPaused,
                  onChanged: (val) => _togglePauseDate(dateStr),
                  activeThumbColor: const Color(0xFF2563EB),
                  inactiveThumbColor: Colors.red,
                  inactiveTrackColor: Colors.red.withValues(alpha: 0.3),
                ),
            ],
          ),
          const SizedBox(height: 24),

          if (isPaused)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.beach_access_rounded,
                      size: 48,
                      color: Colors.red.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Vacation Mode",
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "No deliveries will be made on this date.",
                      style: TextStyle(color: subTextColor, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else if (orders.isNotEmpty)
            Expanded(
              child: ListView.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final items = order['items'] as List<dynamic>? ?? [];

                  String formatTime(Timestamp ts) {
                    final date = ts.toDate();
                    if (_selectedDay != null && date.year == _selectedDay!.year && date.month == _selectedDay!.month && date.day == _selectedDay!.day) {
                      return DateFormat('h:mm a').format(date);
                    }
                    return DateFormat('MMM d - h:mm a').format(date);
                  }

                  String bookingTime = "Unknown";
                  if (order['createdAt'] != null) {
                    bookingTime = formatTime(order['createdAt'] as Timestamp);
                  }

                  String paymentInfo = strings.payUpi;
                  if (order['paymentMethod'] == 'counter') {
                    paymentInfo = strings.settleCounter;
                  } else if (order['paymentMethod'] == 'card') {
                    paymentInfo = "Pay at Counter (Card)";
                  }

                  String pickupInfo = order['pickupTime'] ?? strings.scheduled;
                  if (order['status'] == 'COLLECTED' && order['pickedUpAt'] != null) {
                    pickupInfo = formatTime(order['pickedUpAt'] as Timestamp);
                  } else if (isPast) {
                    pickupInfo = strings.collected;
                  }

                  String rawStatus = order['status'] ?? 'PENDING';
                  String displayStatus = rawStatus;
                  Color statusColor = rawStatus == 'COLLECTED' ? Colors.green : Colors.orange;

                  if (isPast && rawStatus == 'PENDING') {
                    displayStatus = strings.delivered.toUpperCase();
                    statusColor = Colors.green;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF111827).withValues(alpha: 0.5)
                          : const Color(0xFFF9FAFB),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF45A29E).withValues(alpha: 0.2)
                            : const Color(0xFFE5E7EB),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Order #${order['orderId']}",
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              "₹${order['totalAmount']}",
                              style: const TextStyle(
                                color: Color(0xFF2563EB),
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          "${strings.status}: $displayStatus",
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...items.map((item) {
                            final data = item as Map<String, dynamic>;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Text(
                                    "${data['quantity']}x ",
                                    style: TextStyle(
                                      color: subTextColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    data['name'] ?? '',
                                    style: TextStyle(color: subTextColor),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                          Divider(color: subTextColor.withValues(alpha: 0.2)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 14,
                                color: subTextColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${strings.bookedAt}: $bookingTime",
                                style: TextStyle(
                                  color: subTextColor,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.storefront_rounded,
                                size: 14,
                                color: subTextColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${strings.delivery}: $pickupInfo",
                                style: TextStyle(
                                  color: order['status'] == 'COLLECTED' ? Colors.green : subTextColor,
                                  fontSize: 11,
                                  fontWeight: order['status'] == 'COLLECTED' ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.payment_rounded,
                                size: 14,
                                color: subTextColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${strings.payment}: $paymentInfo",
                                style: TextStyle(
                                  color: order['paymentMethod'] == 'counter'
                                      ? Colors.orange
                                      : const Color(0xFF10B981),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            )
          else if (!isPast)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 48,
                      color: subTextColor.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      strings.scheduleTitle,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                CatalogScreen(scheduledDate: _selectedDay),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text(
                        "Add Items",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: Center(
                child: Text(
                  "No orders found for this date.",
                  style: TextStyle(color: subTextColor),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
