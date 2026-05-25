import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/native_upi.dart';
import '../services/razorpay_service.dart';

class PaymentResult {
  final String method;
  final String? upiId;
  final String? txnId;
  const PaymentResult({required this.method, this.upiId, this.txnId});
}

class PaymentSheet extends StatefulWidget {
  final double amount;
  final bool canUseCredit;
  final String merchantUpiId;
  final bool isPreBooking;

  const PaymentSheet({
    super.key,
    required this.amount,
    required this.canUseCredit,
    required this.merchantUpiId,
    this.isPreBooking = false,
  });

  static Future<PaymentResult?> show(
    BuildContext context, {
    required double amount,
    required bool canUseCredit,
    required String merchantUpiId,
    bool isPreBooking = false,
  }) {
    return showModalBottomSheet<PaymentResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentSheet(
        amount: amount,
        canUseCredit: canUseCredit,
        merchantUpiId: merchantUpiId,
        isPreBooking: isPreBooking,
      ),
    );
  }

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  bool _isLoadingApps = true;
  List<Map<String, String>> _installedApps = [];
  String? _launchingApp;
  final TextEditingController _upiController = TextEditingController();
  List<String> _savedUpiIds = [];

  // Razorpay
  late final RazorpayService _razorpayService;
  bool _razorpayReady = false;

  // Payment waiting state
  bool _waitingForPayment = false;
  String? _pendingUpiId;
  String? _pendingTxnRef;

  // Color constants
  static const Color _primaryColor = Color(0xFF2563EB);
  static const Color _successColor = Color(0xFF10B981);
  static const Color _creditColor = Color(0xFF8B5CF6);
  static const String _savedUpiPrefsKey = 'saved_upi_ids';

  @override
  void initState() {
    super.initState();
    _loadApps();
    _loadSavedUpiIds();
    _initRazorpay();
  }

  void _initRazorpay() {
    _razorpayService = RazorpayService(
      onSuccess: _handleRazorpaySuccess,
      onFailure: _handleRazorpayFailure,
      onExternalWallet: _handleExternalWallet,
    );
    _razorpayService.init();
    // Check if key is configured
    _razorpayReady = !RazorpayService.keyId.contains('YourKeyIDHere');
  }

  void _handleRazorpaySuccess(PaymentSuccessResponse response) {
    if (!mounted) return;
    setState(() {
      _waitingForPayment = false;
      _launchingApp = null;
    });
    final txnId = response.paymentId ?? _pendingTxnRef ?? 'TXN_${DateTime.now().millisecondsSinceEpoch}';
    if (_pendingUpiId != null) _saveUpiId(_pendingUpiId!);
    Navigator.pop(
      context,
      PaymentResult(
        method: 'upi_collect',
        upiId: _pendingUpiId,
        txnId: txnId,
      ),
    );
  }

  void _handleRazorpayFailure(PaymentFailureResponse response) {
    if (!mounted) return;
    setState(() {
      _waitingForPayment = false;
      _launchingApp = null;
    });
    final code = response.code ?? 0;
    final msg = response.message ?? 'Payment was not completed';
    // Code 0 = cancelled by user, others = actual failure
    if (code == Razorpay.PAYMENT_CANCELLED) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Payment cancelled'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ));
    } else {
      _showPaymentFailed({'status': 'FAILED', 'message': msg, 'code': code.toString()});
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    if (!mounted) return;
    setState(() {
      _waitingForPayment = false;
      _launchingApp = null;
    });
  }

  @override
  void dispose() {
    _upiController.dispose();
    _razorpayService.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    final apps = await NativeUpi.getInstalledUpiApps();
    if (mounted) {
      setState(() {
        _installedApps = apps;
        _isLoadingApps = false;
      });
    }
  }

  Future<void> _loadSavedUpiIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_savedUpiPrefsKey) ?? [];
      if (mounted) {
        setState(() {
          _savedUpiIds = saved;
        });
      }
    } catch (e) {
      debugPrint('Error loading saved UPI IDs: $e');
    }
  }

  Future<void> _saveUpiId(String upiId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final updated = <String>{..._savedUpiIds, upiId}.toList();
      await prefs.setStringList(_savedUpiPrefsKey, updated);
      if (mounted) {
        setState(() {
          _savedUpiIds = updated;
        });
      }
    } catch (e) {
      debugPrint('Error saving UPI ID: $e');
    }
  }

  Future<void> _processManualUpiPayment(String customerVpa) async {
    if (!mounted) return;
    final txnRef = 'SD_${DateTime.now().millisecondsSinceEpoch}';
    _pendingUpiId = customerVpa;
    _pendingTxnRef = txnRef;

    if (_razorpayReady) {
      // ── RAZORPAY COLLECT: sends payment request to customer's UPI app ──
      setState(() {
        _launchingApp = 'manual';
        _waitingForPayment = true;
      });
      _razorpayService.initiateUpiCollect(
        customerVpa: customerVpa,
        amountPaise: (widget.amount * 100).round(),
        orderId: txnRef,
        description: 'Order Payment - Sawant Dairy',
      );
    } else {
      // ── NO GATEWAY: place order as PAYMENT_AWAITING immediately ──
      // Cart screen will handle creating the Firestore doc + showing the
      // QR waiting screen. We just return the result here.
      Navigator.pop(
        context,
        PaymentResult(
          method: 'upi_pending',
          upiId: customerVpa,
          txnId: txnRef,
        ),
      );
    }
  }

  Future<void> _launchUpiApp(String appId) async {
    setState(() => _launchingApp = appId);
    try {
      final txnRef = 'SD_${DateTime.now().millisecondsSinceEpoch}';
      final response = await NativeUpi.startTransaction(
        receiverUpiId: widget.merchantUpiId,
        receiverName: 'Sawant Dairy',
        transactionRefId: txnRef,
        transactionNote: 'Order Payment',
        amount: widget.amount,
        appPackage: appId,
      );

      if (!mounted) return;
      setState(() => _launchingApp = null);

      if (response['status'] == 'SUCCESS' ||
          response['status'] == 'SUBMITTED') {
        final txnId = (response['txnref'] as String?) ??
            (response['txnid'] as String?) ??
            (response['transactionid'] as String?) ??
            txnRef;
        Navigator.pop(
          context,
          PaymentResult(method: 'upi_$appId', txnId: txnId),
        );
      } else {
        _showPaymentFailed(response);
      }
    } catch (e) {
      debugPrint('UPI Launch Error: $e');
      if (mounted) {
        setState(() => _launchingApp = null);
        _showPaymentFailed({'status': 'ERROR', 'message': e.toString()});
      }
    }
  }

  Widget _buildDynamicUpiApps(Color text, Color sub) {
    if (_isLoadingApps) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Quick-tap UPI app buttons (only if apps detected) ────────────
          if (_installedApps.isNotEmpty) ...[
            _sectionLabel('PAY WITH UPI APP', sub),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _installedApps.map((app) {
                final pkg = app['packageName'] ?? '';
                final name = app['name'] ?? 'UPI App';
                final iconBase64 = app['icon'] ?? '';
                return _UpiAppBtn(
                  label: name,
                  iconBase64: iconBase64,
                  loading: _launchingApp == pkg,
                  disabled: _launchingApp != null && _launchingApp != pkg,
                  onTap: () => _launchUpiApp(pkg),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],

          // ── Manual UPI ID — always shown ─────────────────────────────────
          _sectionLabel('PAY WITH UPI ID', sub),
          const SizedBox(height: 10),

          // Saved UPI IDs chips
          if (_savedUpiIds.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _savedUpiIds.take(3).map((id) {
                return GestureDetector(
                  onTap: () {
                    _upiController.text = id;
                    setState(() {});
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _primaryColor.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history_rounded, size: 12, color: _primaryColor),
                        const SizedBox(width: 4),
                        Text(id,
                            style: TextStyle(
                                color: _primaryColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],

          // UPI ID text field
          StatefulBuilder(
            builder: (context, setLocal) => Column(
              children: [
                TextField(
                  controller: _upiController,
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: text, fontSize: 14),
                  onChanged: (_) => setLocal(() {}),
                  decoration: InputDecoration(
                    hintText: 'e.g., 9876543210@ybl or name@upi',
                    hintStyle: TextStyle(color: sub, fontSize: 13),
                    prefixIcon: Icon(Icons.account_balance_wallet_rounded,
                        color: _primaryColor, size: 18),
                    filled: true,
                    fillColor: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF374151)
                        : const Color(0xFFF3F4F6),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: sub.withValues(alpha: 0.3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: sub.withValues(alpha: 0.3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _primaryColor, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: (_upiController.text.trim().isEmpty ||
                            _launchingApp != null)
                        ? null
                        : () {
                            final upiId =
                                _upiController.text.trim().toLowerCase();

                            if (!upiId.contains('@')) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'UPI ID must contain @ (e.g. 9876543210@ybl)'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            final upiRegex =
                                RegExp(r'^[a-zA-Z0-9._\-+]+@[a-zA-Z0-9]+$');
                            if (!upiRegex.hasMatch(upiId)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Invalid UPI ID. Try: 9876543210@ybl or yourname@upi'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            _processManualUpiPayment(upiId);
                          },
                    icon: _launchingApp == 'manual'
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded,
                            size: 16, color: Colors.white),
                    label: Text(
                      _launchingApp == 'manual' ? 'Opening...' : 'Pay with UPI ID',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _primaryColor,
                      disabledBackgroundColor:
                          Colors.grey.withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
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

  void _showNoAppMessage({String? txnRef, String? method}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F2937) : Colors.white;
    final text = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'No UPI App Found',
          style: TextStyle(color: text, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        content: Text(
          'We couldn\'t find any UPI apps installed on this device. Please use another payment method.',
          style: TextStyle(color: sub, fontSize: 13),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: _primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'OK',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentFailed(Map<String, dynamic> response) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F2937) : Colors.white;
    final text = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    
    final status = response['status'] ?? 'UNKNOWN';
    final code = response['code'] ?? '';
    final message = response['message'] ?? '';
    
    late String title;
    late String msg;
    
    // Provide more descriptive messages based on response
    if (status == 'CANCELLED') {
      title = 'Payment Cancelled';
      msg = 'You cancelled the payment. No order was placed.';
    } else if (message.isNotEmpty) {
      title = 'Payment Failed';
      msg = message;
    } else if (code == 'APP_NOT_FOUND') {
      title = 'UPI App Not Found';
      msg = 'The requested UPI app is not installed. Please use another payment method.';
    } else if (code == 'INVALID_UPI') {
      title = 'Invalid UPI ID';
      msg = 'The UPI ID you entered is invalid. Please check and try again.';
    } else {
      title = 'Payment Failed';
      msg = 'Payment failed with status: $status. Please try again.';
    }
    
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(color: text, fontWeight: FontWeight.w800),
        ),
        content: Text(msg, style: TextStyle(color: sub, fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Try Again',
              style: TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmMethod(String method) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F2937) : Colors.white;
    final text = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    final labels = {
      'counter': (
        'Pay at Counter',
        'Your order will be pre-booked. Pay ₹${widget.amount.toStringAsFixed(0)} when you collect.',
      ),
      'credit': (
        'Buy on Credit',
        'This amount will be added to your account balance. You can settle later.',
      ),
    };
    final (title, msg) =
        labels[method] ?? ('Confirm Payment', 'Place this order?');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(color: text, fontWeight: FontWeight.w800),
        ),
        content: Text(msg, style: TextStyle(color: sub, fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: sub, fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              Navigator.pop(
                context,
                PaymentResult(method: method),
              ); // close sheet
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Confirm Order',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF111827) : Colors.white;
    final surface = isDark ? const Color(0xFF1F2937) : const Color(0xFFF9FAFB);
    final text = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final div = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 40,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 14, bottom: 6),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: div,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              child: Column(
                children: [
                  // Pre-booking banner
                  if (widget.isPreBooking)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bookmark_add_rounded, size: 16, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'PRE-BOOKING — Order will be reserved for your selected date',
                              style: TextStyle(
                                color: Color(0xFFF59E0B),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: widget.isPreBooking
                              ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                              : _primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          widget.isPreBooking ? Icons.bookmark_added_rounded : Icons.lock_rounded,
                          color: widget.isPreBooking ? const Color(0xFFF59E0B) : _primaryColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isPreBooking ? 'Pre-Book Order' : 'Secure Checkout',
                              style: TextStyle(
                                color: text,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              widget.isPreBooking
                                  ? 'Sawant Dairy · Scheduled Delivery'
                                  : 'Sawant Dairy · Click & Collect',
                              style: TextStyle(color: sub, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: widget.isPreBooking
                              ? const Color(0xFFF59E0B).withValues(alpha: 0.1)
                              : _primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: widget.isPreBooking
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.3)
                                : _primaryColor.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          '₹${widget.amount.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: widget.isPreBooking ? const Color(0xFFF59E0B) : _primaryColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // UPI APPS
            _buildDynamicUpiApps(text, sub),

            _divider(div),

            // OTHER METHODS
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel(
                    widget.isPreBooking ? 'BOOKING OPTIONS' : 'OTHER OPTIONS',
                    sub,
                  ),
                  const SizedBox(height: 8),
                  // Pre-booking: show "Book & Pay at Counter" first and highlighted
                  if (widget.isPreBooking)
                    _MethodTile(
                      icon: Icons.bookmark_add_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      label: 'Book & Pay at Counter',
                      subtitle: 'Reserve now — pay ₹${widget.amount.toStringAsFixed(0)} on delivery day',
                      onTap: () => _confirmMethod('counter'),
                      surface: const Color(0xFFF59E0B).withValues(alpha: 0.06),
                      text: text,
                      sub: sub,
                      highlighted: true,
                    )
                  else
                    _MethodTile(
                      icon: Icons.storefront_outlined,
                      iconColor: _successColor,
                      label: 'Pay at Counter',
                      subtitle: 'Settle when you collect your order',
                      onTap: () => _confirmMethod('counter'),
                      surface: surface,
                      text: text,
                      sub: sub,
                    ),
                  if (widget.canUseCredit)
                    _MethodTile(
                      icon: Icons.credit_card_outlined,
                      iconColor: _creditColor,
                      label: 'Buy on Credit',
                      subtitle: 'Add to your account balance',
                      onTap: () => _confirmMethod('credit'),
                      surface: surface,
                      text: text,
                      sub: sub,
                    ),
                ],
              ),
            ),

            // Footer
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 28),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.security_rounded, size: 12, color: sub),
                  const SizedBox(width: 5),
                  Text(
                    '256-bit encrypted · Zero-fee UPI',
                    style: TextStyle(
                      color: sub,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String t, Color sub) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 2),
    child: Text(
      t,
      style: TextStyle(
        color: sub,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.3,
      ),
    ),
  );

  Widget _divider(Color c) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: Divider(height: 1, color: c),
  );
}

// ── UPI App Button ──────────────────────────────────────────────────────────
class _UpiAppBtn extends StatelessWidget {
  final String label;
  final String iconBase64;
  final bool loading;
  final bool disabled;
  final VoidCallback onTap;

  const _UpiAppBtn({
    required this.label,
    required this.iconBase64,
    required this.loading,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1F2937) : const Color(0xFFF9FAFB);
    final border = isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB);

    return SizedBox(
      width: 85,
      child: GestureDetector(
        onTap: disabled ? null : onTap,
        child: AnimatedOpacity(
          opacity: disabled ? 0.4 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                loading
                    ? const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: _PaymentSheetState._primaryColor,
                        ),
                      )
                    : Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: iconBase64.isNotEmpty
                            ? Image.memory(
                                base64Decode(iconBase64),
                                width: 38,
                                height: 38,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: const Color(0xFF475569),
                                child: Center(
                                  child: Text(
                                    label.isNotEmpty
                                        ? label.substring(0, 1)
                                        : 'U',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                const SizedBox(height: 7),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : const Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Other Method Tile ────────────────────────────────────────────────────────
class _MethodTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final Color surface;
  final Color text;
  final Color sub;
  final bool highlighted;

  const _MethodTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.surface,
    required this.text,
    required this.sub,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF374151)
                      : const Color(0xFFE5E7EB)),
              width: highlighted ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            color: text,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        if (highlighted) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'RECOMMENDED',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(subtitle, style: TextStyle(color: sub, fontSize: 11)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: sub),
            ],
          ),
        ),
      ),
    );
  }
}

// ── UPI QR Code Fallback Sheet ────────────────────────────────────────────────
// Shown when the device has no UPI app installed.
// Customer shows this QR on their screen and anyone with a UPI app scans it.
class _UpiQrSheet extends StatefulWidget {
  final String upiUri;
  final double amount;
  final String merchantUpiId;
  final String txnRef;
  final void Function(String txnRef) onPaid;
  final VoidCallback onCancel;

  const _UpiQrSheet({
    required this.upiUri,
    required this.amount,
    required this.merchantUpiId,
    required this.txnRef,
    required this.onPaid,
    required this.onCancel,
  });

  @override
  State<_UpiQrSheet> createState() => _UpiQrSheetState();
}

class _UpiQrSheetState extends State<_UpiQrSheet> {
  static const int _totalSeconds = 10 * 60; // 10 minutes
  late int _remainingSeconds;
  Timer? _timer;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _totalSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      if (_remainingSeconds <= 0) {
        t.cancel();
        // Timer expired — auto-cancel
        if (mounted && !_confirmed) widget.onCancel();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerLabel {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  double get _progress => _remainingSeconds / _totalSeconds;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    const primary = Color(0xFF2563EB);
    final timerColor = _remainingSeconds < 60 ? Colors.red : primary;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Header
              Row(
                children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.qr_code_2_rounded,
                        color: primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Scan & Pay',
                            style: TextStyle(
                                color: textColor,
                                fontSize: 17,
                                fontWeight: FontWeight.w900)),
                        Text(
                          'Ask anyone to scan this QR with their UPI app',
                          style: TextStyle(color: subColor, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Amount chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('₹${widget.amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                            color: primary,
                            fontSize: 28,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(width: 10),
                    Text('to Sawant Dairy',
                        style: TextStyle(
                            color: subColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // QR Code
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: widget.upiUri,
                  version: QrVersions.auto,
                  size: 220,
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

              const SizedBox(height: 8),
              Text(
                widget.merchantUpiId,
                style: TextStyle(
                    color: subColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 20),

              // Countdown timer
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer_outlined, size: 14, color: timerColor),
                      const SizedBox(width: 5),
                      Text(
                        'Expires in $_timerLabel',
                        style: TextStyle(
                            color: timerColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 4,
                      backgroundColor:
                          timerColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation(timerColor),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  // Cancel
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onCancel,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: subColor.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text('Cancel',
                          style: TextStyle(
                              color: subColor,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // I've Paid
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _confirmed
                          ? null
                          : () {
                              setState(() => _confirmed = true);
                              _timer?.cancel();
                              widget.onPaid(widget.txnRef);
                            },
                      icon: const Icon(Icons.check_circle_rounded,
                          size: 18, color: Colors.white),
                      label: const Text(
                        "I've Paid",
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Text(
                'Tap "I\'ve Paid" after completing payment on your UPI app',
                textAlign: TextAlign.center,
                style: TextStyle(color: subColor, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
