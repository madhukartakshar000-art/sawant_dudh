import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_auth/smart_auth.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SmartAuth _smartAuth = SmartAuth.instance;

  // Admin phone numbers — these get role:'admin' on first login
  static const List<String> _adminPhones = ['+919921742331'];

  /// Request the user's phone number from their active SIM card
  Future<String?> requestPhoneNumberFromSim() async {
    try {
      final result = await _smartAuth.requestPhoneNumberHint();
      if (result.hasData) {
        return result.data;
      }
    } catch (e) {
      debugPrint('Error requesting phone number: $e');
    }
    return null;
  }

  /// BULLETPROOF NORMALIZATION
  /// Extracts exactly the last 10 digits and forces the +91 format
  String _normalizeToIndianFormat(String rawPhone) {
    // Strip everything that isn't a number
    final digitsOnly = rawPhone.replaceAll(RegExp(r'\D'), '');
    
    // If somehow less than 10 digits, it's invalid
    if (digitsOnly.length < 10) {
      throw Exception('Invalid phone number length.');
    }
    
    // Grab ONLY the last 10 digits (ignoring any 91 or 0 prefix)
    final last10Digits = digitsOnly.substring(digitsOnly.length - 10);
    return '+91$last10Digits';
  }

  /// Securely stamp the user role on their first login
  Future<void> _stampUserInDatabase(User user) async {
    final userDoc = _firestore.collection('users').doc(user.uid);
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

  /// Send OTP to phone number
  Future<void> sendOtp({
    required String phoneNumber,
    required Function(String verificationId, int? resendToken) onCodeSent,
    required Function(PhoneAuthCredential credential) onVerificationCompleted,
    required Function(FirebaseAuthException exception) onVerificationFailed,
    required Function(String verificationId) onCodeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) async {
    
    // Safely format the number using the new bulletproof method
    String formattedPhone;
    try {
      formattedPhone = _normalizeToIndianFormat(phoneNumber);
    } catch (e) {
      throw Exception('Please enter a valid 10-digit mobile number.');
    }

    debugPrint('OTP ► sending verification SMS to: $formattedPhone');

    await _auth.verifyPhoneNumber(
      phoneNumber: formattedPhone,
      verificationCompleted: onVerificationCompleted,
      verificationFailed: onVerificationFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
      forceResendingToken: forceResendingToken,
    );
  }

  /// Listen for incoming SMS and auto-read OTP
  Future<String?> listenForOtpFromSms() async {
    try {
      final result = await _smartAuth.getSmsWithUserConsentApi();
      if (result.hasData) {
        return result.data?.code;
      }
    } catch (e) {
      debugPrint('Error listening for SMS: $e');
    }
    return null;
  }

  /// CRITICAL: Must be called when the login widget is disposed
  /// or if the user cancels the OTP process
  void stopListeningForSms() {
    _smartAuth.removeUserConsentApiListener();
  }

  /// Verify OTP and sign in user
  Future<UserCredential> verifyOtpAndSignIn({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    final userCredential = await _auth.signInWithCredential(credential);

    if (userCredential.user != null) {
      await _stampUserInDatabase(userCredential.user!);
      await lockSession(userCredential.user!.phoneNumber ?? '');
    }

    return userCredential;
  }

  /// Sign in with credential (auto-verification flow)
  Future<UserCredential> signInWithCredential(PhoneAuthCredential credential) async {
    final userCredential = await _auth.signInWithCredential(credential);

    if (userCredential.user != null) {
      await _stampUserInDatabase(userCredential.user!);
      await lockSession(userCredential.user!.phoneNumber ?? '');
    }

    return userCredential;
  }

  /// Lock the user's session into device storage
  Future<void> lockSession(String phoneNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userPhone', phoneNumber);
  }

  /// Check if user is already logged in (session locked)
  Future<bool> isSessionLocked() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isLoggedIn') ?? false;
  }

  /// Get the locked user's phone number
  Future<String?> getLockedUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userPhone');
  }

  /// Unlock the session (logout)
  Future<void> unlockSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _auth.signOut();
  }

  /// Get current authenticated user
  User? getCurrentUser() {
    return _auth.currentUser;
  }
}