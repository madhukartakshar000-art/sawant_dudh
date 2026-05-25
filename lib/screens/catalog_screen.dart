import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'cart_screen.dart';
import '../widgets/custom_drawer.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../services/catalog_seeder.dart';
import '../l10n/app_strings.dart';

class CatalogScreen extends StatefulWidget {
  final DateTime? scheduledDate;
  const CatalogScreen({super.key, this.scheduledDate});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

const int _kCatalogProductQueryLimit = 500;

List<String> _categoriesFromProductDocs(List<QueryDocumentSnapshot<Object?>> docs) {
  final names = <String>{};
  for (final doc in docs) {
    final data = doc.data() as Map<String, dynamic>;
    if (data['isAvailable'] == false) continue;
    final c = (data['category'] ?? '').toString().trim();
    if (c.isNotEmpty) names.add(c);
  }
  final sorted = names.toList()..sort();
  return ['All', ...sorted];
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _searchQuery = "";
  String _selectedCategory = "All";

  final Map<String, Map<String, dynamic>> _cartMap = {};

  int get _totalCartItems {
    return _cartMap.length;
  }

  void _updateCart(String docId, Product product, ProductVariant variant, double qtyDelta) {
    setState(() {
      final cartKey = '${docId}_${variant.id}';
      final current = (_cartMap[cartKey]?['quantity'] as num?)?.toDouble() ?? 0.0;
      final newQuantity = double.parse((current + qtyDelta).toStringAsFixed(4));

      if (newQuantity <= 0) {
        _cartMap.remove(cartKey);
      } else if (current > 0 || qtyDelta > 0) {
        _cartMap[cartKey] = {
          'data': {
            'name': '${product.name} - ${variant.label}',
            'price': variant.price,
            'unitLabel': variant.label,
            'category': product.category,
          },
          'quantity': newQuantity,
        };
      }
    });
  }

  double _cartTotal() {
    return _cartMap.values.fold<double>(
      0.0,
      (runningTotal, item) =>
          runningTotal + (item['data']['price'] as num).toDouble() * (item['quantity'] as num).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final subTextColor = isDark ? const Color(0xFF8A8D93) : const Color(0xFF6B7280);
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: bgColor,
      drawer: const CustomDrawer(),
      floatingActionButton: _totalCartItems > 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => CartScreen(cartMap: _cartMap, scheduledDate: widget.scheduledDate)))
                    .then((_) => setState(() {}));
              },
              backgroundColor: const Color(0xFF2563EB),
              elevation: 6,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 26),
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Text(
                        '$_totalCartItems',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              label: Text(
                '${strings.viewCart}  ₹${_cartTotal().toStringAsFixed(0)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 0.3),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.catalogTitle, style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 20.sp)),
            if (widget.scheduledDate != null)
              Text('Scheduling for: ${widget.scheduledDate!.day}/${widget.scheduledDate!.month}/${widget.scheduledDate!.year}',
                  style: TextStyle(color: subTextColor, fontSize: 12.sp, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.cloud_download_outlined, color: Colors.blueAccent),
              tooltip: 'SYNC DATABASE',
              onPressed: () async {
                await seedInitialProducts();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Firebase synchronized!'), backgroundColor: Colors.green),
                );
              },
            ),
          if (kDebugMode) const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: bgColor,
            padding: EdgeInsets.all(16.w),
            child: TextField(
              style: TextStyle(color: textColor),
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: strings.searchProducts,
                hintStyle: TextStyle(color: subTextColor),
                prefixIcon: Icon(Icons.search, color: subTextColor),
                filled: true,
                fillColor: isDark ? Colors.black26 : const Color(0xFFF3F4F6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').limit(_kCatalogProductQueryLimit).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error loading catalog.', style: TextStyle(color: textColor)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)));

                final docs = snapshot.data?.docs ?? [];
                final categories = _categoriesFromProductDocs(docs);
                if (!categories.contains(_selectedCategory)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _selectedCategory = 'All');
                  });
                }

                final filteredProducts = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final category = (data['category'] ?? '').toString();
                  final isAvailable = data['isAvailable'] ?? true;

                  if (!isAvailable) return false;
                  return name.contains(_searchQuery) && (_selectedCategory == "All" || category == _selectedCategory);
                }).toList();

                return Column(
                  children: [
                    Container(
                      color: bgColor,
                      height: 60.h,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final isSelected = _selectedCategory == category;
                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 10.h),
                            child: ChoiceChip(
                              label: Text(category),
                              selected: isSelected,
                              onSelected: (selected) => setState(() => _selectedCategory = category),
                              selectedColor: const Color(0xFF2563EB),
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF4B5563)),
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              ),
                              backgroundColor: isDark ? Colors.black26 : const Color(0xFFF3F4F6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                            ),
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: filteredProducts.isEmpty
                          ? Center(child: Text('No products found.', style: TextStyle(color: subTextColor)))
                          : GridView.builder(
                              padding: EdgeInsets.only(left: 16.w, right: 16.w, top: 16.h, bottom: 100.h),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
                                childAspectRatio: MediaQuery.of(context).size.width > 600 ? 0.55 : 0.48, // Taller to prevent overflow
                                crossAxisSpacing: 16.w,
                                mainAxisSpacing: 16.h,
                              ),
                              itemCount: filteredProducts.length,
                              itemBuilder: (context, index) {
                                final data = filteredProducts[index].data() as Map<String, dynamic>;
                                final product = Product.fromMap(filteredProducts[index].id, data);
                                final baseVariant = product.variants.isNotEmpty ? product.variants.first : null;
                                final cartKey = baseVariant != null ? '${product.id}_${baseVariant.id}' : '';
                                final currentQty = (_cartMap[cartKey]?['quantity'] as num?)?.toDouble() ?? 0.0;

                                return ProductCard(
                                  key: ValueKey(product.id),
                                  product: product,
                                  currentQuantity: currentQty,
                                  onUpdateCart: (variant, qtyChange) {
                                    _updateCart(product.id, product, variant, qtyChange);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
