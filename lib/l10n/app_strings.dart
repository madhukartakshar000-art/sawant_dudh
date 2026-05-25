// App-wide string translations for English, Hindi (hi) and Marathi (mr).
// Usage: AppStrings.of(context).homeTitle

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

class AppStrings {
  final String languageCode;
  AppStrings(this.languageCode);

  static AppStrings of(BuildContext context) {
    final code = context.watch<LanguageProvider>().languageCode;
    return AppStrings(code);
  }

  String _t(String en, String hi, String mr) {
    if (languageCode == 'hi') return hi;
    if (languageCode == 'mr') return mr;
    return en;
  }

  // ── General ──────────────────────────────────────────────────
  String get appName        => _t('Sawant Dairy', 'सावंत डेयरी', 'सावंत डेअरी');
  String get loading        => _t('Loading...', 'लोड हो रहा है...', 'लोड होत आहे...');
  String get confirm        => _t('Confirm', 'पुष्टि करें', 'पुष्टी करा');
  String get cancel         => _t('Cancel', 'रद्द करें', 'रद्द करा');
  String get save           => _t('Save', 'सहेजें', 'जतन करा');
  String get logout         => _t('Logout', 'लॉग आउट', 'बाहेर पडा');
  String get settings       => _t('Settings', 'सेटिंग्स', 'सेटिंग्ज');
  String get language       => _t('Language', 'भाषा', 'भाषा');

  // ── Dashboard ─────────────────────────────────────────────────
  String get latestOrder    => _t('LATEST ORDER STATUS', 'नवीनतम ऑर्डर स्थिति', 'नवीनतम ऑर्डर स्थिती');
  String get shopLocation   => _t('SHOP LOCATION', 'दुकान का पता', 'दुकानाचा पत्ता');
  String get pickupHours    => _t('Pickup Hours: 4:00 PM - 9:00 PM', 'पिकअप समय: शाम 4 - रात 9', 'पिकअप वेळ: सायंकाळी 4 - रात्री 9');
  String get openNow        => _t('OPEN NOW', 'अभी खुला', 'आता उघडे');
  String get closed         => _t('CLOSED', 'बंद', 'बंद');
  String get noActiveOrders => _t('No active orders.', 'कोई सक्रिय ऑर्डर नहीं।', 'कोणतेही सक्रिय ऑर्डर नाहीत.');
  String get getDirections  => _t('Directions', 'दिशा', 'दिशा');
  String get deliveryToday  => _t('Pickup: Today', 'पिकअप: आज', 'पिकअप: आज');
  String get delivery       => _t('Pickup Time', 'पिकअप समय', 'पिकअप वेळ');
  String get scanToCollect  => _t('SCAN TO COLLECT', 'कलेक्ट करने के लिए स्कैन करें', 'संकलनासाठी स्कॅन करा');

  // ── Calendar ──────────────────────────────────────────────────
  String get scheduleTitle  => _t('Pickup Schedule', 'पिकअप शेड्यूल', 'पिकअप वेळापत्रक');
  String get delivered      => _t('Picked Up', 'उठाया गया', 'उचलले');
  String get scheduled      => _t('Scheduled', 'निर्धारित', 'नियोजित');
  String get noPauseInfo    => _t('No pickups on this date.', 'इस तारीख को कोई पिकअप नहीं।', 'या तारखेला कोणतेही पिकअप नाही.');
  String get bookedAt       => _t('Booked', 'बुक किया', 'बुक केले');
  String get pickedUpAt     => _t('Picked Up', 'उठाया गया', 'उचलले');
  String get payment        => _t('Payment', 'भुगतान', 'पेमेंट');

  // ── Cart & Catalog ─────────────────────────────────────────────
  String get cart           => _t('My Cart', 'मेरी टोकरी', 'माझी टोपली');
  String get catalog        => _t('Catalog', 'सूची', 'सूची');
  String get catalogTitle   => _t('Fresh Products', 'ताज़ा उत्पाद', 'ताजे उत्पादने');
  String get searchProducts => _t('Search fresh products...', 'ताज़ा उत्पाद खोजें...', 'ताजे उत्पादने शोधा...');
  String get viewCart       => _t('View Cart', 'टोकरी देखें', 'टोपली पहा');
  String get orderNow       => _t('Order Now', 'अभी ऑर्डर करें', 'आत्ता ऑर्डर करा');
  String get total          => _t('Total', 'कुल', 'एकूण');
  String get emptyCart      => _t('Your cart is empty.', 'आपकी टोकरी खाली है।', 'तुमची टोपली रिकामी आहे.');
  String get placeOrder     => _t('Place Order', 'ऑर्डर दें', 'ऑर्डर द्या');
  String get payUpi         => _t('Pay via UPI', 'UPI से भुगतान करें', 'UPI ने पेमेंट करा');
  String get settleCounter  => _t('Settle Later (Ledger)', 'बाद में भुगतान करें', 'नंतर पेमेंट करा');

  // ── Auth ──────────────────────────────────────────────────────
  String get loginTitle     => _t('Welcome Back', 'वापस आएं', 'पुन्हा स्वागत');
  String get loginSubtitle  => _t('Enter your phone number', 'अपना फ़ोन नंबर दर्ज करें', 'आपला फोन नंबर प्रविष्ट करा');
  String get sendOtp        => _t('Send OTP', 'OTP भेजें', 'OTP पाठवा');
  String get verifyOtp      => _t('Verify OTP', 'OTP सत्यापित करें', 'OTP सत्यापित करा');

  // ── Status ────────────────────────────────────────────────────
  String get pending        => _t('PENDING', 'लंबित', 'प्रलंबित');
  String get collected      => _t('COLLECTED', 'एकत्रित', 'संकलित');
  String get status         => _t('Status', 'स्थिति', 'स्थिती');
}
