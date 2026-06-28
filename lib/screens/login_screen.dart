import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'gatekeeper.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _isOtpSent = false;
  String? _verificationId;
  int? _forceResendingToken;

  // Resend cooldown (prevents tripping Firebase's anti-abuse throttle)
  static const int _cooldownDuration = 30;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = _cooldownDuration);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _cooldownSeconds--;
        if (_cooldownSeconds <= 0) timer.cancel();
      });
    });
  }

  Future<void> _sendOtp() async {
    if (_cooldownSeconds > 0) return; // still cooling down

    final digitsOnly = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length != 10) {
      _showErrorSnackBar('Please enter a valid 10-digit mobile number.');
      return;
    }

    _startCooldown();
    setState(() => _isLoading = true);

    try {
      await _authService.sendOtp(
        phoneNumber: _phoneController.text,
        onCodeSent: (String verificationId, int? resendToken) {
          debugPrint('OTP ► codeSent OK (verificationId received) — SMS should arrive');
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _forceResendingToken = resendToken;
            _isOtpSent = true;
          });
          // Immediately start listening for the SMS
          _listenForIncomingOtp();
        },
        onVerificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await _authService.signInWithCredential(credential);
            if (!mounted) return;
            _showSuccessSnackBar();
            _navigateToGatekeeper();
          } catch (e) {
            if (!mounted) return;
            _showErrorSnackBar('Verification failed: ${e.toString()}');
          }
        },
        onVerificationFailed: (FirebaseAuthException e) {
          debugPrint('OTP ✗ verificationFailed → code=${e.code}  message=${e.message}');
          if (!mounted) return;
          _showErrorSnackBar(e.message ?? 'Authentication failed.');
        },
        onCodeAutoRetrievalTimeout: (String verificationId) {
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

  /// Listen for incoming SMS and auto-fill the OTP
  Future<void> _listenForIncomingOtp() async {
    final otp = await _authService.listenForOtpFromSms();
    
    if (otp != null && otp.isNotEmpty && mounted) {
      setState(() {
        _otpController.text = otp;
      });
      // Automatically verify the OTP
      await _verifyOtp();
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
      await _authService.verifyOtpAndSignIn(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      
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
        backgroundColor: const Color(0xFF3B82F6),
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
    _cooldownTimer?.cancel();
    _authService.stopListeningForSms();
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
                    color: Colors.white.withValues(alpha: 0.97), // Clean frosted surface
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.water_drop, size: 48, color: Color(0xFF3B82F6)),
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
                          onTap: () async {
                            // Auto-read phone from SIM when user taps the field
                            final simPhone = await _authService.requestPhoneNumberFromSim();
                            if (simPhone != null && mounted) {
                              final digitsOnly = simPhone.replaceAll(RegExp(r'\D'), '');
                              if (digitsOnly.length >= 10) {
                                setState(() {
                                  _phoneController.text = digitsOnly.substring(digitsOnly.length - 10);
                                });
                              }
                            }
                          },
                          decoration: InputDecoration(
                            prefixText: '+91 ',
                            prefixStyle: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
                            hintText: 'Tap to auto-read from SIM',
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
                          onPressed: _isLoading
                              ? null
                              : (_isOtpSent
                                  ? _verifyOtp
                                  : (_cooldownSeconds > 0 ? null : _sendOtp)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF3B82F6),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF3B82F6).withValues(alpha: 0.4),
                            disabledForegroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text(
                                  _isOtpSent
                                      ? strings.verifyOtp
                                      : (_cooldownSeconds > 0
                                          ? 'Resend in ${_cooldownSeconds}s'
                                          : strings.sendOtp),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),

                      if (_isOtpSent) ...[
                        TextButton(
                          onPressed: _cooldownSeconds > 0 ? null : _sendOtp,
                          child: Text(
                            _cooldownSeconds > 0 ? 'Resend OTP in ${_cooldownSeconds}s' : 'Resend OTP',
                            style: TextStyle(
                              color: _cooldownSeconds > 0 ? const Color(0xFF9CA3AF) : const Color(0xFF3B82F6),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() { _isOtpSent = false; _otpController.clear(); }),
                          child: const Text('Change Number', style: TextStyle(color: Color(0xFF6B7280))),
                        ),
                      ],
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