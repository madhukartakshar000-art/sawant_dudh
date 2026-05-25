import 'package:flutter/material.dart';

/// Clips the BANNER so its bottom edge follows the TOP of an S-curve band.
/// The clip goes from high-on-right to low-on-left (upper-right to lower-left).
class BannerSCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0); // top-left
    path.lineTo(size.width, 0); // top-right
    path.lineTo(size.width, size.height * 0.60); // down right side to ~60%
    // S-curve: sweeps from right (60%) down to left (90%)
    path.cubicTo(
      size.width * 0.70, size.height * 0.60, // CP1: anchors high on right
      size.width * 0.30, size.height * 0.92, // CP2: pulls low on left
      0, size.height * 0.92,                  // endpoint: left side, low
    );
    path.close(); // back to top-left
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Clips the MAP so its top edge follows the BOTTOM of the same S-curve band.
/// The clip reveals the lower-right zone, leaving the upper-left hidden.
class MapSCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    // Start at left side — lower than where banner ended (this is bottom of S-band)
    path.moveTo(0, size.height * 0.38);
    // S-curve going from left (38%) sweeping up to right (8%)
    path.cubicTo(
      size.width * 0.30, size.height * 0.38, // CP1: anchors low on left
      size.width * 0.70, size.height * 0.08, // CP2: pulls high on right
      size.width, size.height * 0.08,         // endpoint: right side, high
    );
    path.lineTo(size.width, size.height); // bottom-right
    path.lineTo(0, size.height);           // bottom-left
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Keep the old clippers too for any future use
class TopDiagonalClipper extends CustomClipper<Path> {
  final double cutHeight;
  const TopDiagonalClipper({this.cutHeight = 28});

  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, cutHeight);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class BottomDiagonalClipper extends CustomClipper<Path> {
  final double cutHeight;
  const BottomDiagonalClipper({this.cutHeight = 28});

  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height - cutHeight);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
