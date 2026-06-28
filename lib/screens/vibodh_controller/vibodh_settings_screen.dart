import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';

class VibodhSettingsScreen extends StatelessWidget {
  final VoidCallback onOpenDrawer;
  const VibodhSettingsScreen({super.key, required this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.inter(fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1),
          onPressed: onOpenDrawer,
        ),
      ),
      body: Center(
        child: Text(
          'Shop Settings Coming Soon',
          style: GoogleFonts.inter(
            color: Colors.grey,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
