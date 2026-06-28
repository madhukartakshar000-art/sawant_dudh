import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

class AdminNotificationTracker extends StatefulWidget {
  final VoidCallback onOpenDrawer;
  
  const AdminNotificationTracker({
    super.key,
    required this.onOpenDrawer,
  });

  @override
  State<AdminNotificationTracker> createState() => _AdminNotificationTrackerState();
}

class _AdminNotificationTrackerState extends State<AdminNotificationTracker> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _filterStatus = 'all'; // all, sent, failed
  DateTimeRange? _dateRange;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 1,
        title: Text(
          'Notification Tracker',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: textColor,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1),
          onPressed: widget.onOpenDrawer,
        ),
      ),
      body: Column(
        children: [
          // ── Filters ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(label: Text('All'), value: 'all'),
                          ButtonSegment(label: Text('Sent ✓'), value: 'sent'),
                          ButtonSegment(label: Text('Failed ✗'), value: 'failed'),
                        ],
                        selected: {_filterStatus},
                        onSelectionChanged: (Set<String> newSelection) {
                          setState(() => _filterStatus = newSelection.first);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () async {
                          final range = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2026),
                            lastDate: DateTime.now(),
                          );
                          if (range != null) {
                            setState(() => _dateRange = range);
                          }
                        },
                        child: Text(
                          _dateRange == null
                              ? 'Select Date Range'
                              : '${DateFormat('MMM d').format(_dateRange!.start)} - ${DateFormat('MMM d').format(_dateRange!.end)}',
                        ),
                      ),
                    ),
                    if (_dateRange != null)
                      IconButton(
                        icon: const Icon(Iconsax.close_circle),
                        onPressed: () => setState(() => _dateRange = null),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),
          // ── Notification List ──
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _buildNotificationStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final notifications = snapshot.data?.docs ?? [];

                if (notifications.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Iconsax.notification,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No notifications',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final doc = notifications[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _NotificationCard(data: data, docId: doc.id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _buildNotificationStream() {
    Query query = _firestore
        .collection('notification_logs')
        .orderBy('timestamp', descending: true);

    // Apply status filter
    if (_filterStatus != 'all') {
      query = query.where('status', isEqualTo: _filterStatus);
    }

    return query.snapshots();
  }
}

class _NotificationCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final String docId;

  const _NotificationCard({required this.data, required this.docId});

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard> {
  bool _isResending = false;

  Future<void> _resendNotification() async {
    setState(() => _isResending = true);
    try {
      // TODO: Call WhatsApp service to resend
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification resent!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final status = widget.data['status'] as String?;
    final isSent = status == 'sent';
    final statusColor = isSent ? Colors.green : Colors.red;

    final timestamp = widget.data['timestamp'] as Timestamp?;
    final timeStr = timestamp != null
        ? DateFormat('MMM d, HH:mm').format(timestamp.toDate())
        : 'N/A';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isSent ? Iconsax.tick_circle5 : Iconsax.close_circle5,
                  color: statusColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.data['phone_number'] ?? 'Unknown',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    status?.toUpperCase() ?? 'UNKNOWN',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[200]?.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.data['message'] ?? '',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!isSent) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 36,
                child: FilledButton.tonal(
                  onPressed: _isResending ? null : _resendNotification,
                  child: _isResending
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Resend'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
