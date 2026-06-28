import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Shown after placing a PAYMENT_AWAITING order.
///
/// The customer sees:
///  - Merchant QR code to scan and pay
///  - Live pulsing "Waiting for payment" indicator
///  - Auto-navigates to home when admin confirms payment (no button needed)
///
/// The shopkeeper:
///  - Sees the order in Vibodh Ops → "Confirm Payment" → Firestore status → PENDING
///  - Customer's screen auto-updates the moment it changes
class UpiPaymentWaitingScreen extends StatefulWidget {
  final String orderId;
  final String firestoreDocId;
  final double amount;
  final String merchantUpiId;
  final String customerUpiId;
  final String txnRef;

  const UpiPaymentWaitingScreen({
    super.key,
    required this.orderId,
    required this.firestoreDocId,
    required this.amount,
    required this.merchantUpiId,
    required this.customerUpiId,
    required this.txnRef,
  });

  @override
  State<UpiPaymentWaitingScreen> createState() =>
      _UpiPaymentWaitingScreenState();
}

class _UpiPaymentWaitingScreenState extends State<UpiPaymentWaitingScreen>
    with TickerProviderStateMixin {
  StreamSubscription<DocumentSnapshot>? _orderSub;
  _WaitState _state = _WaitState.waiting;

  late AnimationController _pulseCtrl;
  late AnimationController _successCtrl;
  late Animation<double> _pulseAnim;
  late Animation<double> _successScale;

  static const _primaryColor = Color(0xFF3B82F6);
  static const _successColor = Color(0xFF10B981);

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _successScale = CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut);

    _listenToOrder();
  }

  void _listenToOrder() {
    _orderSub = FirebaseFirestore.instance
        .collection('orders')
        .doc(widget.firestoreDocId)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final data = snap.data();
      if (data == null) return;

      final status = (data['status'] as String? ?? '').toUpperCase();

      if (status == 'PENDING' || status == 'CONFIRMED') {
        // Payment confirmed by admin!
        _orderSub?.cancel();
        setState(() => _state = _WaitState.success);
        _pulseCtrl.stop();
        _successCtrl.forward();
        // Auto-navigate to home after 2.5 seconds
        Future.delayed(const Duration(milliseconds: 2500), () {
          if (mounted) {
            // Pop back to root (dashboard)
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        });
      } else if (status == 'CANCELLED') {
        _orderSub?.cancel();
        setState(() => _state = _WaitState.failed);
        _pulseCtrl.stop();
      }
    });
  }

  @override
  void dispose() {
    _orderSub?.cancel();
    _pulseCtrl.dispose();
    _successCtrl.dispose();
    super.dispose();
  }

  String get _upiUri =>
      'upi://pay?pa=${Uri.encodeComponent(widget.merchantUpiId)}'
      '&pn=${Uri.encodeComponent('Sawant Dairy')}'
      '&tn=${Uri.encodeComponent('Order Payment ${widget.txnRef}')}'
      '&am=${widget.amount.toStringAsFixed(2)}'
      '&cu=INR';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final card = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return PopScope(
      canPop: _state != _WaitState.waiting,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _state == _WaitState.success
                ? _buildSuccess(textColor, subColor)
                : _state == _WaitState.failed
                    ? _buildFailed(textColor, subColor, card)
                    : _buildWaiting(textColor, subColor, card, isDark),
          ),
        ),
      ),
    );
  }

  // ── Waiting State ──────────────────────────────────────────────────────────
  Widget _buildWaiting(Color text, Color sub, Color card, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
      child: Column(
        children: [
          // Order confirmed badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _primaryColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Iconsax.receipt_2,
                    color: _primaryColor, size: 15),
                const SizedBox(width: 6),
                Text('Order ${widget.orderId}',
                    style: const TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Pulse animation around QR
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, child) => Transform.scale(
              scale: _pulseAnim.value,
              child: child,
            ),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: _primaryColor
                        .withValues(alpha: isDark ? 0.35 : 0.18),
                    blurRadius: 30,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: QrImageView(
                data: _upiUri,
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF1E293B),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Amount
          Text(
            '₹${widget.amount.toStringAsFixed(0)}',
            style: TextStyle(
                color: text,
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: -1),
          ),
          Text('to Sawant Dairy',
              style: TextStyle(color: sub, fontSize: 14)),

          const SizedBox(height: 6),
          Text(
            widget.merchantUpiId,
            style: const TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),

          const SizedBox(height: 28),

          // Waiting indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: _primaryColor.withValues(alpha: 0.15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: const AlwaysStoppedAnimation(_primaryColor),
                    backgroundColor:
                        _primaryColor.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Waiting for payment confirmation...',
                    style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Instructions
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _step('1', 'Scan the QR above with your UPI app', sub),
                const SizedBox(height: 10),
                _step('2', 'Pay ₹${widget.amount.toStringAsFixed(0)} to Sawant Dairy', sub),
                const SizedBox(height: 10),
                _step('3', 'Your order confirms automatically — no button needed!', sub),
              ],
            ),
          ),

          if (widget.customerUpiId.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Iconsax.info_circle,
                      color: Color(0xFFF59E0B), size: 15),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Paying from: ${widget.customerUpiId}',
                      style: const TextStyle(
                          color: Color(0xFFF59E0B),
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _step(String num, String label, Color sub) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(num,
                style: const TextStyle(
                    color: _primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: TextStyle(color: sub, fontSize: 13, height: 1.4)),
        ),
      ],
    );
  }

  // ── Success State ─────────────────────────────────────────────────────────
  Widget _buildSuccess(Color text, Color sub) {
    return Center(
      key: const ValueKey('success'),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _successScale,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: _successColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Iconsax.tick_circle5,
                    color: _successColor, size: 64),
              ),
            ),
            const SizedBox(height: 28),
            Text('Payment Confirmed! 🎉',
                style: TextStyle(
                    color: text,
                    fontSize: 24,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Text(
              'Your order ${widget.orderId} is now being prepared.',
              textAlign: TextAlign.center,
              style: TextStyle(color: sub, fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 8),
            Text('Taking you back...',
                style: TextStyle(
                    color: sub.withValues(alpha: 0.6), fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // ── Failed / Cancelled State ───────────────────────────────────────────────
  Widget _buildFailed(Color text, Color sub, Color card) {
    return Center(
      key: const ValueKey('failed'),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Iconsax.close_circle5,
                  color: Colors.red, size: 58),
            ),
            const SizedBox(height: 24),
            Text('Order Cancelled',
                style: TextStyle(
                    color: text,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Text(
              'Payment was not confirmed. Your order has been cancelled.',
              textAlign: TextAlign.center,
              style: TextStyle(color: sub, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
              style: FilledButton.styleFrom(
                backgroundColor: _primaryColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 14),
              ),
              child: const Text('Back to Home',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

enum _WaitState { waiting, success, failed }
