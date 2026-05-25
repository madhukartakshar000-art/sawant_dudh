import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ADDED: Required for database stamping

import 'gatekeeper.dart';
import '../l10n/app_strings.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  bool _isOtpSent = false;
  String? _verificationId;
  int? _forceResendingToken;

  String _formatIndianPhoneNumber(String rawPhone) {
    final digitsOnly = rawPhone.replaceAll(RegExp(r'\D'), '');
    return '+91$digitsOnly';
  }

  // Admin phone numbers — these get role:'admin' on first login
  static const List<String> _adminPhones = ['+919921742331'];

  // Securely stamps the user role on their first login
  Future<void> _stampUserInDatabase(User user) async {
    final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = await userDoc.get();

    if (!snapshot.exists) {
      final isAdmin = _adminPhones.contains(user.phoneNumber);
      await userDoc.set({
        'phone': user.phoneNumber,
        'role': isAdmin ? 'admin' : 'customer',
        'current_bill_total': 0.0,
        'credit_limit': isAdmin ? 999999.0 : 0.0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _sendOtp() async {
    final digitsOnly = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length != 10) {
      _showErrorSnackBar('Please enter a valid 10-digit mobile number.');
      return;
    }
    final formattedPhone = _formatIndianPhoneNumber(digitsOnly);
    setState(() => _isLoading = true);

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            // UPDATED: Stamp user during auto-verification
            final userCredential = await _auth.signInWithCredential(credential);
            if (!mounted) return;
            
            if (userCredential.user != null) {
              await _stampUserInDatabase(userCredential.user!);
            }
            
            if (!mounted) return;
            _showSuccessSnackBar();
            _navigateToGatekeeper();
          } catch (e) {
            if (!mounted) return;
            _showErrorSnackBar('Verification failed: ${e.toString()}');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          _showErrorSnackBar(e.message ?? 'Authentication failed.');
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _forceResendingToken = resendToken;
            _isOtpSent = true;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        forceResendingToken: _forceResendingToken,
      );
    } catch (e) {
      _showErrorSnackBar('Unable to send OTP.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showErrorSnackBar('Please enter the 6-digit OTP.');
      return;
    }
    setState(() => _isLoading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      
      // UPDATED: Stamp user during manual OTP entry
      final userCredential = await _auth.signInWithCredential(credential);
      if (userCredential.user != null) {
        await _stampUserInDatabase(userCredential.user!);
      }
      
      if (!mounted) return;
      _showSuccessSnackBar();
      _navigateToGatekeeper();
    } catch (e) {
      _showErrorSnackBar('Invalid OTP.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Access Granted.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF2563EB),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToGatekeeper() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Gatekeeper()));
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          Image.network(
            'https://images.unsplash.com/photo-1628088062854-d1870b4553da?q=80&w=1000&auto=format&fit=crop',
            fit: BoxFit.cover,
          ),
          // Dark Overlay
          Container(color: Colors.black.withValues(alpha: 0.5)),
          
          // Login Form Overlaid
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95), // Premium frosted feel
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 20, offset: const Offset(0, 10)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.water_drop, size: 48, color: Color(0xFF2563EB)),
                      const SizedBox(height: 16),
                      Text(
                        strings.loginTitle,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF111827)),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.loginSubtitle,
                        style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      if (!_isOtpSent) ...[
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          enabled: !_isLoading,
                          decoration: InputDecoration(
                            prefixText: '+91 ',
                            prefixStyle: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
                            hintText: 'Enter Mobile Number',
                            filled: true,
                            fillColor: const Color(0xFFF3F4F6),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            counterText: '',
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          enabled: !_isLoading,
                          textAlign: TextAlign.center,
                          style: const TextStyle(letterSpacing: 8),
                          decoration: InputDecoration(
                            hintText: '000000',
                            filled: true,
                            fillColor: const Color(0xFFF3F4F6),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            counterText: '',
                          ),
                        ),
                      ],
                      
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : (_isOtpSent ? _verifyOtp : _sendOtp),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text(_isOtpSent ? strings.verifyOtp : strings.sendOtp, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      
                      if (_isOtpSent)
                        TextButton(
                          onPressed: () => setState(() { _isOtpSent = false; _otpController.clear(); }),
                          child: const Text('Change Number', style: TextStyle(color: Color(0xFF2563EB))),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}