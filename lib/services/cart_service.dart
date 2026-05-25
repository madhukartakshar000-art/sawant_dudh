import 'package:flutter/foundation.dart';

import '../models/product.dart';

class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  final Map<Product, double> _items = <Product, double>{};

  Map<Product, double> get items => Map<Product, double>.unmodifiable(_items);

  int get itemCount {
    return _items.entries.fold<int>(0, (int total, MapEntry<Product, double> entry) {
      return total + entry.value.toInt();
    });
  }

  int get totalBill => _items.entries.fold<int>(
        0,
        (int total, MapEntry<Product, double> entry) {
          final price = entry.key.variants.isNotEmpty
              ? entry.key.variants.first.price
              : 0.0;
          return total + (price * entry.value).toInt();
        },
      );

  double quantityFor(Product product) => _items[product] ?? 0.0;

  double _getIncrementValue(Product product) {
    final label = product.variants.isNotEmpty
        ? product.variants.first.label.toLowerCase()
        : '';
    if (label.contains('l') || label.contains('litre')) return 0.5;
    if (label.contains('kg') || label.contains('kilo')) return 0.25;
    return 1.0;
  }

  void addProduct(Product product) {
    final double increment = _getIncrementValue(product);
    _items.update(
      product,
      (double current) => double.parse((current + increment).toStringAsFixed(2)),
      ifAbsent: () => increment,
    );
    notifyListeners();
  }

  void removeProduct(Product product) {
    final double current = _items[product] ?? 0.0;
    final double decrement = _getIncrementValue(product);
    final double newValue = current - decrement;

    if (newValue <= 0) {
      _items.remove(product);
    } else {
      _items[product] = double.parse(newValue.toStringAsFixed(2));
    }
    notifyListeners();
  }
}
