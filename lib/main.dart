import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'providers/language_provider.dart';
import 'services/catalog_seeder.dart';
import 'services/connectivity_service.dart';
import 'services/pickup_reminder_service.dart';

// Global Master Switch for Light/Dark Mode
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Initialize pickup reminder service for notifications
  await PickupReminderService.initialize();
  
  // Force sync the database on startup
  await seedInitialProducts();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()..startMonitoring()),
      ],
      child: const ShudhApp(),
    ),
  );
}

class ShudhApp extends StatelessWidget {
  const ShudhApp({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, _) {
        return ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) {
            return MaterialApp(
              title: 'Shudh by Sawant Dairy',
              debugShowCheckedModeBanner: false,

              // Locale
              locale: langProvider.locale,
              supportedLocales: const [Locale('en'), Locale('hi'), Locale('mr')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],

              // Theme Engine — centralised teal-emerald design system
              themeMode: currentMode,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,

              home: const SplashScreen(),
            );
          }
        );
      },
    );
  }
}