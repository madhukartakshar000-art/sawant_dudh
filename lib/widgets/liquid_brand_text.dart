import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class LiquidBrandText extends StatelessWidget {
  final double? fontSize;
  
  const LiquidBrandText({
    super.key,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/shudhsplash.png',
      width: fontSize ?? 160.w, // Using screenutil scaling based on the passed font size equivalent
      fit: BoxFit.contain,
    );
  }
}
