import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

// ─── PRECISE S-FLOW CLIPPERS ────────────────────────────────────────────────
// Designed to match the "Horizontal -> Curve -> 45deg -> Curve -> Horizontal" flow.

class _BannerPathClipper extends CustomClipper<ui.Path> {
  @override
  ui.Path getClip(Size size) {
    final path = ui.Path();
    final w = size.width;
    final h = size.height;
    
    // Restore original aesthetic: dx = 280, but shrink it if width is too small (phones)
    final dx = w < 350 ? w * 0.8 : 280.0; 
    final dy = dx; // Maintain 45 degree angle
    
    // Center the incline vertically based on original 520-height ratio
    final centerY = h * 0.46; 
    final inclineY1 = centerY + (dy / 2);
    final inclineY2 = centerY - (dy / 2);
    
    final startX = (w - dx) / 2;
    final endX = startX + dx;

    path.moveTo(0, 0);
    path.lineTo(w, 0);
    path.lineTo(w, inclineY2);
    
    // Right horizontal segment
    path.lineTo(endX + 20, inclineY2);
    
    // Curve into incline
    path.cubicTo(
      endX, inclineY2,
      endX - 10, inclineY2 + 10,
      endX - 20, inclineY2 + 20,
    );
    
    // Straight 45 degree incline
    path.lineTo(startX + 20, inclineY1 - 20);
    
    // Curve into left horizontal
    path.cubicTo(
      startX + 10, inclineY1 - 10,
      startX, inclineY1,
      startX - 20, inclineY1,
    );
    
    path.lineTo(0, inclineY1);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<ui.Path> o) => true;
}

class _MapPathClipper extends CustomClipper<ui.Path> {
  @override
  ui.Path getClip(Size size) {
    final path = ui.Path();
    final w = size.width;
    final h = size.height;
    final thickness = 44.0; // Thickness of the white flow

    // Match same logic as Banner clipper
    final dx = w < 350 ? w * 0.8 : 280.0;
    final dy = dx;
    
    final centerY = (h * 0.46) + thickness;
    final inclineY1 = centerY + (dy / 2);
    final inclineY2 = centerY - (dy / 2);
    
    final startX = (w - dx) / 2;
    final endX = startX + dx;

    path.moveTo(0, inclineY1);
    path.lineTo(startX - 20, inclineY1);
    
    // Curve into incline
    path.cubicTo(
      startX, inclineY1,
      startX + 10, inclineY1 - 10,
      startX + 20, inclineY1 - 20,
    );
    
    // Straight 45 degree incline
    path.lineTo(endX - 20, inclineY2 + 20);
    
    // Curve into right horizontal
    path.cubicTo(
      endX - 10, inclineY2 + 10,
      endX, inclineY2,
      endX + 20, inclineY2,
    );
    
    path.lineTo(w, inclineY2);
    path.lineTo(w, h);
    path.lineTo(0, h);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<ui.Path> o) => true;
}

// ─── COMBINED WIDGET ─────────────────────────────────────────────────────────

class BannerMapSection extends StatelessWidget {
  final Color subTextColor;
  final bool isAdmin;

  const BannerMapSection({super.key, required this.subTextColor, this.isAdmin = false});

  Future<void> _openDirections() async {
    try {
      final Uri url = Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=18.587701488015846,73.86213174314886');
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        debugPrint('Could not launch directions');
      }
    } catch (e) {
      debugPrint('Error opening directions: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final firestore = FirebaseFirestore.instance;

    // Strictly 50% of screen height as requested
    final sectionHeight = MediaQuery.of(context).size.height * 0.5;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        // Shadow only on sides and top to allow bottom merge
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: Container(
          height: sectionHeight,
          color: isDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0), // Medium Gray background
          child: Stack(
            children: [
              // ── VOLUMETRIC MILK FLOW ─────────────────────────────────────
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).scaffoldBackgroundColor,
                        Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.8),
                        Theme.of(context).scaffoldBackgroundColor,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              // Sub-highlight to simulate liquid gloss
              Positioned(
                top: sectionHeight * 0.38,
                left: -100,
                right: -100,
                child: Transform.rotate(
                  angle: -0.785,
                  child: Container(
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.0),
                          Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.4),
                          Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ── MAP LAYER (Bottom-Right Region) ───────────────────────────
              Positioned.fill(
                child: ClipPath(
                  clipper: _MapPathClipper(),
                  child: Container(
                    color: isDark ? const Color(0xFF1A202C) : Colors.white,
                    child: FlutterMap(
                      options: const MapOptions(
                        initialCenter: LatLng(18.59371530083573, 73.85618430124363),
                        initialZoom: 15.0,
                        interactionOptions: InteractionOptions(flags: InteractiveFlag.all),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.sawantdairy.app',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: const LatLng(18.58771530083573, 73.86218430124363),
                              width: 120,
                              height: 120,
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
                                      ],
                                    ),
                                    child: const Text(
                                      "Find us here",
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                    ),
                                  ),
                                  const Icon(Iconsax.location5, color: Colors.red, size: 50),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── BANNER LAYER (Top-Left Region) ────────────────────────────
              Positioned.fill(
                child: ClipPath(
                  clipper: _BannerPathClipper(),
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance.collection('app_settings').doc('banner').snapshots(),
                    builder: (context, snapshot) {
                      String? imageUrl;
                      if (snapshot.hasData && snapshot.data!.exists) {
                        final data = snapshot.data!.data() as Map<String, dynamic>;
                        imageUrl = data['imageUrl'];
                      }
                      final ImageProvider bgImage = imageUrl != null
                          ? NetworkImage(imageUrl) as ImageProvider
                          : const AssetImage('assets/images/banner.png');

                      return Container(
                        decoration: BoxDecoration(
                          image: DecorationImage(image: bgImage, fit: BoxFit.cover, alignment: Alignment.centerLeft),
                        ),
                        child: Container(
                          padding: const EdgeInsets.only(left: 24, top: 0),
                          child: Transform.translate(
                            offset: const Offset(0, 15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 56), 
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Stack(
                                            children: [
                                              // THE GREY BORDER LAYER
                                              Text(
                                                "SAWANT DAIRY",
                                                style: GoogleFonts.cinzel(
                                                  fontSize: 20, 
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 4.0,
                                                  foreground: Paint()
                                                    ..style = PaintingStyle.stroke
                                                    ..strokeWidth = 3
                                                    ..color = Colors.grey.shade800,
                                                ),
                                              ),
                                              // THE WHITE TEXT LAYER
                                              Text(
                                                "SAWANT DAIRY",
                                                style: GoogleFonts.cinzel(
                                                  color: Colors.white, 
                                                  fontSize: 20, 
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 4.0,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Flexible(
                                      child: Padding(
                                        padding: const EdgeInsets.only(right: 24),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            "Pure & Natural",
                                            style: GoogleFonts.dancingScript(
                                              color: const Color(0xFF0F172A),
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              shadows: [
                                                Shadow(
                                                  color: Colors.white.withValues(alpha: 0.5),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 1),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                // THE STYLISH LIQUID BEAM LINE
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 1.5,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.white.withValues(alpha: 0.0),
                                              Colors.white.withValues(alpha: 0.6),
                                              Colors.white.withValues(alpha: 0.0),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),





              // ── SHOP STATUS & TIMING (Super-Stylish Liquid Bar) ───────────
              Positioned(
                top: sectionHeight * 0.46, // Center it on the flow line
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(2), // Outer Glow Border
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(42),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.8),
                          AppPalette.primary.withValues(alpha: 0.3),
                          Colors.white.withValues(alpha: 0.8),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.primary.withValues(alpha: 0.15),
                          blurRadius: 25,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(40),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.65), // Milky Base
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.6),
                              width: 1.5,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Pure Liquid Icon
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppPalette.primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.water_drop_rounded, size: 24, color: AppPalette.primary),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      "PICKUP TIMING", // Updated from PICKUP
                                      style: TextStyle(
                                        color: AppPalette.primary, 
                                        fontWeight: FontWeight.w900, 
                                        fontSize: 10,
                                        letterSpacing: 2.0,
                                      ),
                                    ),
                                    const Text(
                                      "04:00 PM - 09:00 PM",
                                      style: TextStyle(
                                        color: Color(0xFF0F172A), 
                                        fontWeight: FontWeight.w900, 
                                        fontSize: 16,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 28),
                                // --- LIVE SHOP PULSE CHIP/TOGGLE ---
                                StreamBuilder<DocumentSnapshot>(
                                  stream: firestore.collection('metadata').doc('shop').snapshots(),
                                  builder: (context, pulseSnapshot) {
                                    bool isOpen = false;
                                    if (pulseSnapshot.hasData && pulseSnapshot.data!.exists) {
                                      isOpen = (pulseSnapshot.data!.data() as Map<String, dynamic>)['is_open'] ?? false;
                                    }

                                    return Row(
                                      children: [
                                        if (isAdmin)
                                          Switch.adaptive(
                                            value: isOpen,
                                            activeTrackColor: const Color(0xFF00C853),
                                            onChanged: (val) {
                                              firestore.collection('metadata').doc('shop').set({'is_open': val}, SetOptions(merge: true));
                                            },
                                          ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: isOpen 
                                                ? [const Color(0xFF00E676), const Color(0xFF00C853)]
                                                : [const Color(0xFFFF1744), const Color(0xFFD50000)],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius: BorderRadius.circular(20),
                                            boxShadow: [
                                              BoxShadow(
                                                color: (isOpen ? const Color(0xFF00C853) : const Color(0xFFD50000)).withValues(alpha: 0.4),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            isOpen ? "OPEN" : "CLOSED",
                                            style: const TextStyle(
                                              color: Colors.white, 
                                              fontWeight: FontWeight.w900, 
                                              fontSize: 12,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Positioned(
                bottom: 24,
                left: 24,
                child: FloatingActionButton.extended(
                  onPressed: _openDirections,
                  backgroundColor: AppPalette.primary, // Nature Green
                  elevation: 4,
                  icon: const Icon(Iconsax.map, color: Colors.white),
                  label: Text(
                    strings.getDirections, 
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
