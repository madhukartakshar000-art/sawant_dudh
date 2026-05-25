import 'dart:io';

void main() {
  final file = File('lib/widgets/product_card.dart');
  var content = file.readAsStringSync();

  // Change Image Header from Expanded(flex:4) to just Expanded
  content = content.replaceFirst('Expanded(\n                flex: 4,', 'Expanded(');
  
  // Change Content from Expanded(flex:5) to just Padding
  content = content.replaceFirst('Expanded(\n                flex: 5,\n                child: Padding(', 'Padding(');
  
  // Remove the closing bracket of Expanded(flex:5)
  // The structure was:
  //              Expanded(
  //                flex: 5,
  //                child: Padding(
  //                   ...
  //                ),
  //              ),
  // So we need to remove the trailing ), before ],
  content = content.replaceFirst('),\n              ),\n            ],\n          ),', '),\n            ],\n          ),');

  file.writeAsStringSync(content);
}
