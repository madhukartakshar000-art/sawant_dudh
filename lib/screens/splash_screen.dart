import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';

import 'login_screen.dart';
import 'gatekeeper.dart';
import '../providers/language_provider.dart';
import 'language_selection_screen.dart';
import '../widgets/liquid_brand_text.dart';
import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    // Setup smooth fade-in animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _animationController.forward();

    // Hold the screen for 2.5 seconds, then route
    Timer(const Duration(milliseconds: 2500), _routeUser);
  }

  void _routeUser() async {
    if (!mounted) return;
    
    final isFirstLaunch = await LanguageProvider.isFirstLaunch();
    if (!mounted) return;

    if (isFirstLaunch) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const LanguageSelectionScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => 
            user == null ? const LoginScreen() : const Gatekeeper(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Premium Background Image
          // Premium Nature/Milk Background
          Image.asset(
            'assets/images/pure_milk_splash.png',
            fit: BoxFit.cover,
          ),
          // Nature Gradient Overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppPalette.primary.withValues(alpha: 0.25), // Blue brand tint
                  AppPalette.primaryDark.withValues(alpha: 0.65), // Deep blue fade
                ],
              ),
            ),
          ),
          // The Branding
          FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    const LiquidBrandText(fontSize: 640),
                    // Top splashing droplet
                    Positioned(
                      top: -15,
                      right: 5,
                      child: Transform.rotate(
                        angle: 0.4,
                        child: const Icon(
                          Icons.water_drop,
                          color: Colors.white,
                          size: 44,
                        ),
                      ),
                    ),
                    // Small flying droplet
                    Positioned(
                      top: 30,
                      right: -15,
                      child: Transform.rotate(
                        angle: 1.0,
                        child: const Icon(
                          Icons.water_drop,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    // Bottom trailing droplet
                    Positioned(
                      bottom: 15,
                      left: -5,
                      child: Transform.rotate(
                        angle: -0.6,
                        child: const Icon(
                          Icons.water_drop,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'by Sawant Dairy',
                  style: GoogleFonts.dancingScript(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.9),
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 80.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Developed by',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.6),
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'VIBODH',
                        style: GoogleFonts.syncopate(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF6B7280), // Subtle slate grey
                          letterSpacing: 8.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}