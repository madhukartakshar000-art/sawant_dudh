import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class ShopSettingsScreen extends StatefulWidget {
  const ShopSettingsScreen({super.key});

  @override
  State<ShopSettingsScreen> createState() => _ShopSettingsScreenState();
}

class _ShopSettingsScreenState extends State<ShopSettingsScreen> {
  bool _isLoading = true;
  bool _isSaving = false;

  // Firestore Controllers
  final TextEditingController _upiVpaController = TextEditingController();
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _complianceIdController = TextEditingController();

  String _openTime = '06:00 AM';
  String _closeTime = '10:00 PM';

  // SharedPreferences values
  bool _hapticEnabled = true;
  bool _audioEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _upiVpaController.dispose();
    _shopNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _complianceIdController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      // 1. Fetch Firestore data
      final doc = await FirebaseFirestore.instance.doc('metadata/shop').get();
      if (doc.exists) {
        final data = doc.data() ?? {};
        _upiVpaController.text = data['upi_vpa'] ?? '';
        _openTime = data['open_time'] ?? '06:00 AM';
        _closeTime = data['close_time'] ?? '10:00 PM';
        _shopNameController.text = data['shop_name'] ?? '';
        _addressController.text = data['address'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _complianceIdController.text = data['compliance_id'] ?? '';
      }

      // 2. Fetch local SharedPreferences data
      final prefs = await SharedPreferences.getInstance();
      _hapticEnabled = prefs.getBool('haptic_enabled') ?? true;
      _audioEnabled = prefs.getBool('audio_enabled') ?? true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading settings: $e'),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);

    try {
      // 1. Save to Firestore with server timestamp
      await FirebaseFirestore.instance.doc('metadata/shop').set({
        'upi_vpa': _upiVpaController.text.trim(),
        'open_time': _openTime,
        'close_time': _closeTime,
        'shop_name': _shopNameController.text.trim(),
        'address': _addressController.text.trim(),
        'phone': _phoneController.text.trim(),
        'compliance_id': _complianceIdController.text.trim(),
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2. Save local preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('haptic_enabled', _hapticEnabled);
      await prefs.setBool('audio_enabled', _audioEnabled);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Configuration saved successfully'),
            backgroundColor: Colors.green[600],
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  TimeOfDay _parseTimeString(String timeString) {
    try {
      final format = DateFormat('hh:mm a');
      final dateTime = format.parse(timeString);
      return TimeOfDay(hour: dateTime.hour, minute: dateTime.minute);
    } catch (e) {
      return TimeOfDay.now();
    }
  }

  String _formatTimeOfDay(TimeOfDay timeOfDay) {
    final now = DateTime.now();
    final dateTime =
        DateTime(now.year, now.month, now.day, timeOfDay.hour, timeOfDay.minute);
    final format = DateFormat('hh:mm a');
    return format.format(dateTime);
  }

  Future<void> _selectTime(BuildContext context, bool isOpening) async {
    final currentTime = isOpening ? _openTime : _closeTime;
    final initialTimeOfDay = _parseTimeString(currentTime);

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTimeOfDay,
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            primaryColor: Colors.blue,
            canvasColor: const Color(0xFF1A1F3A),
          ),
          child: child ?? const SizedBox(),
        );
      },
    );

    if (picked != null) {
      if (mounted) {
        final formattedTime = _formatTimeOfDay(picked);
        setState(() {
          if (isOpening) {
            _openTime = formattedTime;
          } else {
            _closeTime = formattedTime;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark mode background
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Text(
          'Shop Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              children: [
                _buildSectionCard(
                  title: 'Financial Configuration',
                  children: [
                    _buildTextField(
                      controller: _upiVpaController,
                      label: 'UPI VPA ID (e.g., sawantdairy@sbi)',
                      icon: Iconsax.wallet_money,
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                _buildSectionCard(
                  title: 'Standard Operating Hours',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Iconsax.sun_1, color: Colors.blueAccent, size: 24.w),
                      title: Text('Opening Time', style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                      trailing: Text(
                        _openTime,
                        style: TextStyle(color: Colors.white70, fontSize: 14.sp),
                      ),
                      onTap: () => _selectTime(context, true),
                    ),
                    Divider(color: Colors.white24, height: 1.h),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Iconsax.moon, color: Colors.indigoAccent, size: 24.w),
                      title: Text('Closing Time', style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                      trailing: Text(
                        _closeTime,
                        style: TextStyle(color: Colors.white70, fontSize: 14.sp),
                      ),
                      onTap: () => _selectTime(context, false),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                _buildSectionCard(
                  title: 'Business Identity',
                  children: [
                    _buildTextField(
                      controller: _shopNameController,
                      label: 'Shop Name',
                      icon: Iconsax.shop,
                    ),
                    SizedBox(height: 12.h),
                    _buildTextField(
                      controller: _addressController,
                      label: 'Physical Address',
                      icon: Iconsax.location,
                    ),
                    SizedBox(height: 12.h),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'Contact Number',
                      icon: Iconsax.call,
                      keyboardType: TextInputType.phone,
                    ),
                    SizedBox(height: 12.h),
                    _buildTextField(
                      controller: _complianceIdController,
                      label: 'GST / Udyam Number',
                      icon: Iconsax.shield_tick,
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                _buildSectionCard(
                  title: 'Terminal Preferences',
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Haptic Feedback', style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                      value: _hapticEnabled,
                      activeThumbColor: Colors.blueAccent,
                      onChanged: (bool value) {
                        setState(() {
                          _hapticEnabled = value;
                        });
                      },
                    ),
                    Divider(color: Colors.white24, height: 1.h),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Audio Alerts', style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                      value: _audioEnabled,
                      activeThumbColor: Colors.blueAccent,
                      onChanged: (bool value) {
                        setState(() {
                          _audioEnabled = value;
                        });
                      },
                    ),
                  ],
                ),
                SizedBox(height: 80.h), // space for FAB
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving ? null : _saveSettings,
        backgroundColor: _isSaving ? Colors.grey : Colors.blueAccent,
        icon: _isSaving
            ? SizedBox(
                width: 24.w,
                height: 24.h,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Iconsax.save_2, color: Colors.white),
        label: Text(
          _isSaving ? 'Saving...' : 'Save Configuration',
          style: TextStyle(color: Colors.white, fontSize: 16.sp),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Card(
      color: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: Colors.blueAccent,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.h),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: Colors.white, fontSize: 16.sp),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white54, fontSize: 14.sp),
        prefixIcon: Icon(icon, color: Colors.white54, size: 20.w),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.r),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.r),
          borderSide: const BorderSide(color: Colors.blueAccent),
        ),
        filled: true,
        fillColor: const Color(0xFF0F172A),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      ),
    );
  }
}
