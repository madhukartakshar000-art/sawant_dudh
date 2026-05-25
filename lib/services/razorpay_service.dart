import 'package:razorpay_flutter/razorpay_flutter.dart';

/// Wraps Razorpay checkout for UPI Collect payments.
///
/// Flow:
///   1. Customer types their UPI ID (e.g. 9876543210@ybl)
///   2. [initiateUpiCollect] sends a collect request to that VPA
///   3. Customer gets a push notification on their UPI app
///   4. Customer approves → [onSuccess] fires with transaction ID
///   5. Customer rejects → [onFailure] fires with reason
///
/// Replace [keyId] with your live Razorpay Key ID before going live.
/// Test key: rzp_test_... | Live key: rzp_live_...
class RazorpayService {
  // ─── Replace with your Razorpay Key ID ──────────────────────────────────
  static const String keyId = 'rzp_test_YourKeyIDHere';
  // ────────────────────────────────────────────────────────────────────────

  Razorpay? _razorpay;

  final void Function(PaymentSuccessResponse) onSuccess;
  final void Function(PaymentFailureResponse) onFailure;
  final void Function(ExternalWalletResponse) onExternalWallet;

  RazorpayService({
    required this.onSuccess,
    required this.onFailure,
    required this.onExternalWallet,
  });

  void init() {
    _razorpay = Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, onSuccess);
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, onFailure);
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, onExternalWallet);
  }

  /// Sends a UPI Collect request to [customerVpa].
  /// [orderId] is a unique reference for this transaction.
  /// [amountPaise] is the amount in paise (₹1 = 100 paise).
  /// [customerName] and [customerEmail] are optional but help Razorpay.
  void initiateUpiCollect({
    required String customerVpa,
    required int amountPaise,
    required String orderId,
    String customerName = 'Customer',
    String customerEmail = 'customer@sawantdairy.com',
    String customerPhone = '9999999999',
    String description = 'Order Payment - Sawant Dairy',
  }) {
    final options = <String, dynamic>{
      'key': keyId,
      'amount': amountPaise,
      'name': 'Sawant Dairy',
      'description': description,
      'order_id': '', // Leave empty for client-side; use server order_id in production
      'prefill': {
        'name': customerName,
        'email': customerEmail,
        'contact': customerPhone,
        'method': 'upi',
        'vpa': customerVpa, // Pre-fills customer's UPI ID → sends collect request
      },
      'method': {
        'upi': true,
        'card': false,
        'netbanking': false,
        'wallet': false,
        'emi': false,
      },
      'theme': {
        'color': '#2563EB',
        'backdrop_color': '#0F172A',
        'hide_topbar': false,
      },
      'notes': {
        'order_ref': orderId,
        'merchant': 'Sawant Dairy',
      },
      'retry': {
        'enabled': true,
        'max_count': 2,
      },
      'timeout': 600, // 10 minutes in seconds
      'send_sms_hash': true,
      'allow_rotation': false,
    };

    _razorpay!.open(options);
  }

  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }
}
