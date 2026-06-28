import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_strings.dart';
import '../utils/diagonal_clippers.dart';

class DashboardMap extends StatelessWidget {
  final Color cardColor;
  final Color borderColor;
  final List<BoxShadow> shadow;

  const DashboardMap({
    super.key,
    required this.cardColor,
    required this.borderColor,
    required this.shadow,
  });

  Future<void> _openDirections() async {
    try {
      final double lat = 18.587701488015846;
      final double lng = 73.86213174314886;
      final Uri url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        debugPrint('Could not launch directions');
      }
    } catch (e) {
      debugPrint('Error opening directions: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 270,
      decoration: BoxDecoration(boxShadow: shadow),
      child: ClipPath(
        clipper: MapSCurveClipper(),
        child: Stack(
          children: [
            FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(18.587701488015846, 73.86213174314886),
                initialZoom: 15.0,
                interactionOptions: InteractionOptions(
                  flags: InteractiveFlag.all,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sawantdairy.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: const LatLng(18.587701488015846, 73.86213174314886),
                      width: 80,
                      height: 80,
                      child: const Icon(
                        Iconsax.location5,
                        color: Colors.red,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              bottom: 16,
              right: 16,
              child: FloatingActionButton.extended(
                onPressed: _openDirections,
                backgroundColor: const Color(0xFF2563EB),
                icon: const Icon(Iconsax.routing, color: Colors.white),
                label: Text(
                  AppStrings.of(context).getDirections,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
