import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../theme/app_theme.dart';
import 'vibodh_ops_screen.dart';
import 'vibodh_history_screen.dart';
import 'vibodh_drawer.dart';
import 'vibodh_catalog_manager.dart';
import 'shop_settings_screen.dart';
import 'vibodh_transactions_screen.dart';
import 'vibodh_analytics_screen.dart';
import 'vibodh_financial_ledger_screen.dart';
import 'vibodh_customers_screen.dart';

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
    } else if (index == 4) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => VibodhCustomersScreen(onOpenDrawer: () => Navigator.pop(context))));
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
          color: isDark ? AppPalette.darkSurface : AppPalette.surface,
          border: Border(
            top: BorderSide(
              color: isDark ? AppPalette.darkBorder : AppPalette.border,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentBottomNavIndex,
          onTap: (index) {
            setState(() {
              _currentBottomNavIndex = index;
            });
          },
          backgroundColor: isDark ? AppPalette.darkSurface : AppPalette.surface,
          selectedItemColor: isDark ? AppPalette.darkPrimary : AppPalette.primary,
          unselectedItemColor: isDark ? AppPalette.darkInkMuted : AppPalette.inkMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Iconsax.flash_1),
              activeIcon: Icon(Iconsax.flash_15),
              label: 'Operations',
            ),
            BottomNavigationBarItem(
              icon: Icon(Iconsax.box),
              activeIcon: Icon(Iconsax.box5),
              label: 'Inventory',
            ),
            BottomNavigationBarItem(
              icon: Icon(Iconsax.receipt_2),
              activeIcon: Icon(Iconsax.receipt_21),
              label: 'Transactions',
            ),
          ],
        ),
      ),
    );
  }
}
