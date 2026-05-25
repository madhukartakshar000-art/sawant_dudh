import 'dart:async';
import 'package:flutter/material.dart';

/// Mixin to handle mathematically precise hour rollovers without battery drain.
/// Mix this into the State of the widget that displays the Chronos QR/PIN.
mixin ChronosStateMixin<T extends StatefulWidget> on State<T> {
  Timer? _hourTimer;

  @override
  void initState() {
    super.initState();
    _scheduleExactHourRollover();
  }

  void _scheduleExactHourRollover() {
    final now = DateTime.now();
    // Calculate exact start of the NEXT hour
    final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);
    final durationToNextHour = nextHour.difference(now);

    _hourTimer?.cancel();
    _hourTimer = Timer(durationToNextHour, () {
      if (mounted) {
        // Trigger a rebuild precisely on the hour rollover
        setState(() {}); 
        // Recursively schedule the next hour
        _scheduleExactHourRollover(); 
      }
    });
  }

  @override
  void dispose() {
    _hourTimer?.cancel();
    super.dispose();
  }
}
