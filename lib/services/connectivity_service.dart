import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:http/http.dart' as http;

/// Service to monitor network connectivity
class ConnectivityService extends ChangeNotifier {
  static final ConnectivityService _instance = ConnectivityService._internal();

  factory ConnectivityService() {
    return _instance;
  }

  ConnectivityService._internal();

  bool _isOnline = true;
  Timer? _checkTimer;
  final Duration _checkInterval = const Duration(seconds: 10);

  bool get isOnline => _isOnline;
  String get statusText => _isOnline ? 'Online' : 'Offline';

  /// Start monitoring connectivity
  void startMonitoring() {
    debugPrint('CONNECTIVITY: Starting network monitoring');
    _checkConnectivity();
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(_checkInterval, (_) => _checkConnectivity());
  }

  /// Stop monitoring connectivity
  void stopMonitoring() {
    debugPrint('CONNECTIVITY: Stopping network monitoring');
    _checkTimer?.cancel();
  }

  /// Manual connectivity check
  Future<void> _checkConnectivity() async {
    try {
      final result = await http.get(
        Uri.parse('https://www.google.com'),
      ).timeout(const Duration(seconds: 3));

      final newStatus = result.statusCode == 200;
      if (newStatus != _isOnline) {
        _isOnline = newStatus;
        debugPrint('CONNECTIVITY: Status changed to $_isOnline');
        notifyListeners();
      }
    } catch (e) {
      if (_isOnline) {
        _isOnline = false;
        debugPrint('CONNECTIVITY: Device is offline');
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }
}
