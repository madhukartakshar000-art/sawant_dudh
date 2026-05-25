import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import 'splash_screen.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final bool fromSettings;
  const LanguageSelectionScreen({super.key, this.fromSettings = false});

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String? _selected;

  final List<Map<String, String>> _languages = [
    {'code': 'en', 'name': 'English', 'native': 'English', 'iconText': 'A'},
    {'code': 'hi', 'name': 'Hindi', 'native': 'हिंदी', 'iconText': 'अ'},
    {'code': 'mr', 'name': 'Marathi', 'native': 'मराठी', 'iconText': 'म'},
  ];

  @override
  void initState() {
    super.initState();
    final currentCode = context.read<LanguageProvider>().languageCode;
    _selected = currentCode;
  }

  void _apply() async {
    if (_selected == null) return;
    await context.read<LanguageProvider>().setLanguage(_selected!);
    if (mounted) {
      if (widget.fromSettings) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const SplashScreen()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0D1117) : const Color(0xFFF9FAFB);
    final cardColor = isDark ? const Color(0xFF1F2833) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final subText = isDark ? const Color(0xFF8A8D93) : const Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.fromSettings) ...[
                IconButton(
                  icon: Icon(Icons.arrow_back, color: textColor),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 40),

              // Header
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.language, color: Color(0xFF2563EB), size: 32),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Choose Language', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor)),
                      Text('भाषा चुनें / भाषा निवडा', style: TextStyle(fontSize: 13, color: subText)),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 48),

              // Language cards
              ..._languages.map((lang) {
                final isSelected = _selected == lang['code'];
                return GestureDetector(
                  onTap: () => setState(() => _selected = lang['code']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF2563EB).withValues(alpha: 0.08) : cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF2563EB) : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: isDark
                          ? []
                          : [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF2563EB) : (isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB)),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            lang['iconText']!,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: isSelected ? Colors.white : textColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(lang['native']!, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textColor)),
                            Text(lang['name']!, style: TextStyle(fontSize: 13, color: subText)),
                          ],
                        ),
                        const Spacer(),
                        if (isSelected)
                          const Icon(Icons.check_circle, color: Color(0xFF2563EB), size: 24),
                      ],
                    ),
                  ),
                );
              }),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _selected != null ? _apply : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: const Text('Continue', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
