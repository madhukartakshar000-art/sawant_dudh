import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import 'catalog_screen.dart';
import 'dashboard_screen.dart';
import 'calendar_screen.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _screens = [
    DashboardScreen(onNavigateToTab: _onItemTapped),
    const CatalogScreen(),
    const CalendarScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

@override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      
      // --- ROUTING ENGINE ---
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
          
      // --- NAVIGATION BAR ---
      bottomNavigationBar: _buildBottomNav(),
    );
  }

   // ============================================================================
  // ZONE A: YOUR PRESERVED UI COMPONENTS
  // ============================================================================

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: isDark ? AppPalette.darkBorder : AppPalette.border),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).colorScheme.surface,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).hintColor,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.sp),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 12.sp),
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Iconsax.home),
            activeIcon: Icon(Iconsax.home5),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.shop),
            activeIcon: Icon(Iconsax.shop5),
            label: 'Catalog',
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.calendar),
            activeIcon: Icon(Iconsax.calendar5),
            label: 'Schedule',
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // ZONE B: THE LOCKDOWN ENGINE
  // ============================================================================


}