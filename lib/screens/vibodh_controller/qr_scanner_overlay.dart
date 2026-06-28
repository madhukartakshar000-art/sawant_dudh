import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import '../../utils/pin_helper.dart';
import '../../utils/haptic_helper.dart';

class QRScannerOverlay extends StatefulWidget {
  const QRScannerOverlay({super.key});

  @override
  State<QRScannerOverlay> createState() => _QRScannerOverlayState();
}

class _QRScannerOverlayState extends State<QRScannerOverlay> {
  final TextEditingController _pinController = TextEditingController();
  bool _isProcessing = false;
  bool _isScannerReady = false;
  String? _lastScannedValue; // Prevent duplicate scans
  late MobileScannerController cameraController;

  @override
  void initState() {
    super.initState();
    cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      autoStart: true,
    );
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      // Request camera permissions and start scanner
      await Future.delayed(const Duration(milliseconds: 500)); // Allow camera to initialize
      if (mounted) {
        setState(() => _isScannerReady = true);
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _verifyOrder(String orderId, {String? pin}) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      // Normalize Order ID
      final cleanOrderId = orderId.trim().toUpperCase();
      
      // Find the order with this orderId (not docId, the human-readable one)
      final snapshot = await FirebaseFirestore.instance
          .collection('orders')
          .where('orderId', isEqualTo: cleanOrderId)
          .where('status', isEqualTo: 'PENDING')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        _showError("Order $cleanOrderId not found or already collected.");
        _lastScannedValue = null; // Allow rescanning
        return;
      }

      final doc = snapshot.docs.first;
      
      // If PIN is provided, validate it
      if (pin != null) {
        if (!PinHelper.isValidPin(cleanOrderId, pin)) {
          _showError("Invalid PIN fallback.");
          return;
        }
      }

      // Success!
      await doc.reference.update({
        'status': 'COLLECTED',
        'collectedAt': FieldValue.serverTimestamp(),
      });

      HapticHelper.success();
      if (mounted) {
        _lastScannedValue = null; // Reset for next scan
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("✓ Order #$cleanOrderId Verified & Collected!"),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Order verification error: $e');
      _showError("Verification failed: $e");
      _lastScannedValue = null; // Allow rescanning on error
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String msg) {
    HapticHelper.error();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Spacer(),
              Text(
                "VERIFY ORDER",
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: 2.0,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Iconsax.close_circle, size: 24),
              ),
            ],
          ),
          Text(
            _isScannerReady ? "🟢 Camera Ready" : "🟡 Initializing Camera...",
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _isScannerReady ? Colors.green : Colors.orange,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          
          // --- CAMERA VIEW ---
          Container(
            height: 260,
            width: 260,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.5), width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
                  final scannedValue = barcode.rawValue!.trim();
                  
                  // Prevent duplicate scans
                  if (_lastScannedValue == scannedValue) {
                    return;
                  }
                  
                  _lastScannedValue = scannedValue;
                  debugPrint('Scanned QR: $scannedValue');
                  
                  // Extract Order ID - it might be just the ID or contain extra data
                  // Format could be: "SD-1234" or "http://..?orderId=SD-1234" etc
                  String? orderId;
                  if (scannedValue.contains('SD-')) {
                    // Extract SD-XXXX pattern
                    final match = RegExp(r'(SD-\d{4})').firstMatch(scannedValue);
                    orderId = match?.group(0);
                  } else if (scannedValue.startsWith('SD')) {
                    orderId = scannedValue;
                  }
                  
                  if (orderId != null && orderId.isNotEmpty) {
                    _verifyOrder(orderId);
                  } else {
                    _showError('Invalid QR code. Order ID not found.');
                  }
                  break;
                }
              }
            },
          ),
                  // Scan Overlay UI
                  Center(
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 40),
          Text(
            "OR ENTER PIN FALLBACK",
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: Colors.grey,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),

          // --- PIN ENTRY ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 12.0,
                    ),
                    onChanged: (value) {
                      // Auto-submit when 4 digits entered
                      if (value.length == 4 && !_isProcessing) {
                        _verifyByPinOnly(value);
                      }
                    },
                    decoration: InputDecoration(
                      counterText: "",
                      filled: true,
                      fillColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      hintText: "0000",
                      hintStyle: const TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  height: 64,
                  width: 64,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: IconButton(
                    onPressed: () {
                      // How do we know the orderId if they only enter the PIN?
                      // The user said "Manual Override: A text field to enter the 4-digit Unique PIN"
                      // Usually, PIN alone isn't enough unless we scan the Order ID first or they enter both.
                      // But in this flow, maybe we assume the PIN is unique enough across pending orders?
                      // No, PinHelper needs orderId. 
                      // Let's ask for Order ID + PIN or just allow searching by PIN?
                      // Actually, if we have a small queue, we can check all pending orders.
                      _verifyByPinOnly(_pinController.text);
                    },
                    icon: const Icon(Iconsax.tick_circle, color: Colors.white, size: 32),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_isProcessing) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  Future<void> _verifyByPinOnly(String pin) async {
    if (pin.length < 4 || _isProcessing) return;
    setState(() => _isProcessing = true);
    
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('orders')
          .where('status', isEqualTo: 'PENDING')
          .limit(50) // Limit to recent pending orders for performance
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final orderId = data['orderId'] as String?;
        
        if (orderId != null && PinHelper.isValidPin(orderId, pin)) {
          await _verifyOrder(orderId);
          return;
        }
      }
      _showError("No matching order found for PIN: $pin");
    } catch (e) {
      debugPrint('PIN search error: $e');
      _showError("Search failed: $e");
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}
