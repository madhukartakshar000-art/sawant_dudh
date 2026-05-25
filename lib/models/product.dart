class ProductVariant {
  final String id; // e.g., '500ml', '1L', '250g'
  final String label;
  final double price;

  ProductVariant({required this.id, required this.label, required this.price});

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'price': price,
      };

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      id: map['id'] ?? '',
      label: map['label'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
    );
  }
}

class Product {
  final String id;
  final String name;
  final String category;
  final String? imageUrl;
  final List<ProductVariant> variants;
  final bool isAvailable;
  final double stockQuantity;
  final bool isVariableWeight;
  final double minWeight;
  final String unitType;
  Product({
    required this.id,
    required this.name,
    required this.category,
    this.imageUrl,
    required this.variants,
    this.isAvailable = true,
    this.stockQuantity = 0.0,
    this.isVariableWeight = false,
    this.minWeight = 0.25,
    this.unitType = '',
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'imageUrl': imageUrl,
        'variants': variants.map((v) => v.toMap()).toList(),
        'isAvailable': isAvailable,
        'stockQuantity': stockQuantity,
        'is_variable_weight': isVariableWeight,
        'min_weight': minWeight,
        'unit_type': unitType,
      };

  factory Product.fromMap(String id, Map<String, dynamic> map) {
    return Product(
      id: id,
      name: map['name'] ?? '',
      category: map['category'] ?? 'Uncategorized',
      imageUrl: map['imageUrl'],
      isAvailable: map['isAvailable'] ?? true,
      stockQuantity: (map['stockQuantity'] as num?)?.toDouble() ?? 100.0,
      isVariableWeight: map['is_variable_weight'] ?? false,
      minWeight: (map['min_weight'] as num?)?.toDouble() ?? 0.25,
      unitType: map['unit_type'] ?? '',
      variants: (map['variants'] as List<dynamic>?)
              ?.map((v) => ProductVariant.fromMap(v as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
