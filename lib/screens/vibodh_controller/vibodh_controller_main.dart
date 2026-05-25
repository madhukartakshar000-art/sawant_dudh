import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'vibodh_ops_screen.dart';
import 'vibodh_history_screen.dart';
import 'vibodh_drawer.dart';
import 'vibodh_catalog_manager.dart';
import 'shop_settings_screen.dart';
import 'vibodh_transactions_screen.dart';
import 'vibodh_analytics_screen.dart';
import 'vibodh_financial_ledger_screen.dart';

class VibodhControllerMain extends StatefulWidget {
  const VibodhControllerMain({super.key});

  @override
  State<VibodhControllerMain> createState() => _VibodhControllerMainState();
}

class _VibodhControllerMainState extends State<VibodhControllerMain> {
  int _currentBottomNavIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  void _onDrawerItemTapped(int index) {
    Navigator.pop(context); // Close the drawer
    
    // Push the corresponding screen if tapped
    if (index == 0) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => VibodhFinancialLedgerScreen(onOpenDrawer: () => Navigator.pop(context))));
    } else if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => VibodhHistoryScreen(onOpenDrawer: () => Navigator.pop(context))));
    } else if (index == 2) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => VibodhAnalyticsScreen(onOpenDrawer: () => Navigator.pop(context))));
    } else if (index == 3) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopSettingsScreen()));
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      VibodhOpsScreen(onOpenDrawer: _openDrawer),
      VibodhCatalogManager(onOpenDrawer: _openDrawer),
      VibodhTransactionsScreen(onOpenDrawer: _openDrawer),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      key: _scaffoldKey,
      drawer: VibodhDrawer(
        currentIndex: -1,
        onItemSelected: _onDrawerItemTapped,
      ),
      body: screens[_currentBottomNavIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            )
          ]
        ),
        child: BottomNavigationBar(
          currentIndex: _currentBottomNavIndex,
          onTap: (index) {
            setState(() {
              _currentBottomNavIndex = index;
            });
          },
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          selectedItemColor: const Color(0xFF3B82F6),
          unselectedItemColor: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade400,
          selectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 12),
          unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 12),
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.flash_on_rounded), label: 'Operations'),
            BottomNavigationBarItem(icon: Icon(Icons.inventory_2_rounded), label: 'Inventory'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'Transactions'),
          ],
        ),
      ),
    );
  }
}
