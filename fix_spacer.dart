import 'dart:io';

void main() {
  final file = File('lib/widgets/product_card.dart');
  var content = file.readAsStringSync();

  content = content.replaceFirst('const Spacer(),', 'SizedBox(height: 8.h),');

  file.writeAsStringSync(content);
}
