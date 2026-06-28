import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconsax/iconsax.dart';

import '../main.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/language_selection_screen.dart';

class CustomDrawer extends StatefulWidget {
  const CustomDrawer({super.key});

  @override
  State<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {
  late Future<DocumentSnapshot> _userDataFuture;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userDataFuture = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userPhone = user?.phoneNumber ?? 'Unknown Number';
    final isDark = themeNotifier.value == ThemeMode.dark;

    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // ── User Header with Real Data ──
          FutureBuilder<DocumentSnapshot>(
            future: _userDataFuture,
            builder: (context, snapshot) {
              String fullName = 'Shudh Customer';
              String profileImageUrl = '';

              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>;
                fullName = data['full_name'] ?? 'Shudh Customer';
                profileImageUrl = data['profile_image_url'] ?? '';
              }

              return UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.primary, width: 3)),
                ),
                accountName: Text(
                  fullName,
                  style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
                ),
                accountEmail: Text(
                  userPhone,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, letterSpacing: 1.2, fontWeight: FontWeight.bold),
                ),
                currentAccountPicture: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                  child: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    backgroundImage: profileImageUrl.isNotEmpty
                        ? NetworkImage(profileImageUrl)
                        : null,
                    child: profileImageUrl.isEmpty
                        ? const Icon(Iconsax.user, color: Colors.white, size: 30)
                        : null,
                  ),
                ),
              );
            },
          ),
          
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
          SwitchListTile(
            secondary: Icon(isDark ? Iconsax.moon : Iconsax.sun_1, color: Theme.of(context).colorScheme.primary),
            title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600)),
            value: isDark,
            activeThumbColor: Theme.of(context).colorScheme.primary,
            onChanged: (value) {
              themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
              Navigator.pop(context); 
            },
          ),

          ListTile(
            leading: Icon(Iconsax.global, color: Theme.of(context).colorScheme.primary),
            title: const Text('Language / भाषा', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const LanguageSelectionScreen(fromSettings: true)));
            },
          ),
          const Divider(),

          ListTile(
            leading: Icon(Iconsax.home, color: Theme.of(context).colorScheme.primary),
            title: Text('Home Dashboard', style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
            onTap: () {
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const HomeScreen()), (route) => false);
            },
          ),

          ListTile(
            leading: const Icon(Iconsax.user_edit),
            title: const Text('Update Profile', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
            },
          ),

          // ── Preferences Section ──
          const Padding(
            padding: EdgeInsets.only(left: 16, top: 16, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('PREFERENCES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
            ),
          ),

          _PreferencesSection(userPhone: userPhone),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Iconsax.logout, color: Colors.redAccent),
            title: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800)),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _PreferencesSection extends StatefulWidget {
  final String userPhone;
  
  const _PreferencesSection({required this.userPhone});

  @override
  State<_PreferencesSection> createState() => _PreferencesSectionState();
}

class _PreferencesSectionState extends State<_PreferencesSection> {
  late Future<DocumentSnapshot> _preferencesFuture;
  TimeOfDay? _selectedPickupTime;
  bool _useDefaultPickupTime = false;
  bool _whatsappNotificationEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _preferencesFuture = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final snapshot = await _preferencesFuture;
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        final prefs = data['preferences'] as Map<String, dynamic>? ?? {};
        
        if (mounted) {
          setState(() {
            _useDefaultPickupTime = prefs['use_default_pickup_time'] ?? false;
            _whatsappNotificationEnabled = prefs['whatsapp_notifications_enabled'] ?? false;
            
            if (prefs['default_pickup_time'] != null) {
              final timeParts = (prefs['default_pickup_time'] as String).split(':');
              _selectedPickupTime = TimeOfDay(
                hour: int.parse(timeParts[0]),
                minute: int.parse(timeParts[1]),
              );
            }
          });
        }
      }
    }
  }

  Future<void> _selectPickupTime(BuildContext context) async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedPickupTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null && mounted) {
      setState(() => _selectedPickupTime = pickedTime);
      await _savePreferences();
    }
  }

  Future<void> _savePreferences() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final timeString = _selectedPickupTime != null
          ? '${_selectedPickupTime!.hour.toString().padLeft(2, '0')}:${_selectedPickupTime!.minute.toString().padLeft(2, '0')}'
          : null;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'preferences.use_default_pickup_time': _useDefaultPickupTime,
            'preferences.default_pickup_time': timeString,
            'preferences.whatsapp_notifications_enabled': _whatsappNotificationEnabled,
          });

      if (mounted && _whatsappNotificationEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp notifications enabled for your orders!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving preferences: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Pickup Window ──
        ListTile(
          leading: const Icon(Iconsax.clock),
          title: const Text('Default Pickup Time', style: TextStyle(fontWeight: FontWeight.w600)),
          trailing: SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    _selectedPickupTime?.format(context) ?? 'Not set',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                const Icon(Iconsax.arrow_right_3, size: 18),
              ],
            ),
          ),
          onTap: () => _selectPickupTime(context),
        ),

        // ── Use Default Pickup Time Toggle ──
        SwitchListTile(
          secondary: const Icon(Iconsax.repeate_one),
          title: const Text('Use Default Time', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Auto-fill pickup time for all orders', style: TextStyle(fontSize: 12)),
          value: _useDefaultPickupTime,
          activeThumbColor: Theme.of(context).colorScheme.primary,
          onChanged: (value) async {
            setState(() => _useDefaultPickupTime = value);
            await _savePreferences();
          },
        ),

        const Divider(),

        // ── WhatsApp Notifications ──
        SwitchListTile(
          secondary: const Icon(Iconsax.notification),
          title: const Text('WhatsApp Notifications', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Receive notifications on WhatsApp:', style: TextStyle(fontSize: 11)),
              const SizedBox(height: 4),
              Text(
                '• Order confirmation\n• Pickup reminder (when packed)\n• Pickup reminders every 15 min',
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
            ],
          ),
          value: _whatsappNotificationEnabled,
          activeThumbColor: Theme.of(context).colorScheme.primary,
          onChanged: (value) async {
            setState(() => _whatsappNotificationEnabled = value);
            await _savePreferences();
          },
        ),

        if (_whatsappNotificationEnabled)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withValues(alpha: 0.1),
                border: Border.all(color: const Color(0xFF25D366), width: 1.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Iconsax.tick_circle5, color: Color(0xFF25D366), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Notifications will be sent to ${widget.userPhone}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF25D366),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}