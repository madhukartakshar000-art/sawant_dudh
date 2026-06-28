import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import 'cart_screen.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/payment_sheet.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../services/catalog_seeder.dart';
import '../services/local_product_cache.dart';
import '../services/connectivity_service.dart';
import '../theme/app_theme.dart';
import '../l10n/app_strings.dart';

class CatalogScreen extends StatefulWidget {
  final DateTime? scheduledDate;
  const CatalogScreen({super.key, this.scheduledDate});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

const int _kCatalogProductQueryLimit = 500;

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

  /// DEBUG ONLY: fires a real ₹1 UPI payment to the merchant VPA so the
  /// payment flow can be tested without building a cart.
  Future<void> _testOneRupeePayment() async {
    final result = await PaymentSheet.show(
      context,
      amount: 1.0,
      canUseCredit: false,
      merchantUpiId: 'Q584381474@ybl',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == null
              ? 'Test ₹1 payment cancelled'
              : 'Test ₹1 payment started via ${result.method}'
                  '${result.txnId != null ? ' • ${result.txnId}' : ''}',
        ),
        backgroundColor: result == null ? Colors.grey.shade700 : AppPalette.primary,
      ),
    );
  }

  /// Persistent "View Bag" bar shown at the bottom when the cart has items,
  /// mirroring the reference catalog screen.
  Widget _buildViewBagBar(BuildContext context, bool isDark) {
    final strings = AppStrings.of(context);
    final ink = isDark ? AppPalette.darkInk : AppPalette.ink;
    final muted = isDark ? AppPalette.darkInkMuted : AppPalette.inkMuted;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppPalette.darkSurface : AppPalette.surface,
        border: Border(
          top: BorderSide(color: isDark ? AppPalette.darkBorder : AppPalette.border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 16.w, 12.h),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total items in bag',
                      style: TextStyle(fontSize: 12.sp, color: muted, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '$_totalCartItems ${_totalCartItems == 1 ? 'item' : 'items'}  ·  ₹${_cartTotal().toStringAsFixed(0)}',
                      style: TextStyle(fontSize: 16.sp, color: ink, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          CartScreen(cartMap: _cartMap, scheduledDate: widget.scheduledDate),
                    ),
                  ).then((_) => setState(() {}));
                },
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
                ),
                child: Text(strings.viewCart),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = isDark ? AppPalette.darkInk : AppPalette.ink;
    final subTextColor = isDark ? AppPalette.darkInkMuted : AppPalette.inkMuted;
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: bgColor,
      drawer: const CustomDrawer(),
      bottomSheet: _totalCartItems > 0 ? _buildViewBagBar(context, isDark) : null,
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
              icon: const Icon(Icons.currency_rupee_rounded, color: AppPalette.primary),
              tooltip: 'TEST ₹1 PAYMENT',
              onPressed: _testOneRupeePayment,
            ),
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.cloud_download_outlined, color: AppPalette.primary),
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
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
            child: TextField(
              style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: strings.searchProducts,
                prefixIcon: Icon(Iconsax.search_normal, color: subTextColor, size: 20.w),
              ),
            ),
          ),
          // Offline indicator
          ListenableBuilder(
            listenable: ConnectivityService(),
            builder: (context, _) {
              final isOnline = ConnectivityService().isOnline;
              if (!isOnline) {
                return Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  color: Colors.orange.shade100,
                  child: Row(
                    children: [
                      Icon(Iconsax.cloud_cross, color: Colors.orange.shade700, size: 20),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          'Offline Mode - Showing cached items',
                          style: TextStyle(color: Colors.orange.shade700, fontWeight: FontWeight.w600, fontSize: 13.sp),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _loadProductsOfflineFirst(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error loading catalog.', style: TextStyle(color: textColor)));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppPalette.primary));

                final docs = snapshot.data ?? [];
                final categories = _categoriesFromProducts(docs);
                if (!categories.contains(_selectedCategory)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _selectedCategory = 'All');
                  });
                }

                final filteredProducts = docs.where((product) {
                  final name = product.name.toLowerCase();
                  final category = product.category;
                  final isAvailable = product.isAvailable;

                  if (!isAvailable) return false;
                  return name.contains(_searchQuery) && (_selectedCategory == "All" || category == _selectedCategory);
                }).toList();

                return Column(
                  children: [
                    Container(
                      color: bgColor,
                      height: 56.h,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 6.h),
                        itemCount: categories.length,
                        separatorBuilder: (_, i) => SizedBox(width: 8.w),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final isSelected = _selectedCategory == category;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedCategory = category),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              alignment: Alignment.center,
                              padding: EdgeInsets.symmetric(horizontal: 18.w),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppPalette.primary
                                    : (isDark ? Colors.white10 : AppPalette.surface),
                                borderRadius: BorderRadius.circular(30.r),
                                border: Border.all(
                                  color: isSelected
                                      ? AppPalette.primary
                                      : (isDark ? AppPalette.darkBorder : AppPalette.border),
                                ),
                              ),
                              child: Text(
                                category,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : subTextColor,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                  fontSize: 13.sp,
                                ),
                              ),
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
                                childAspectRatio: MediaQuery.of(context).size.width > 600 ? 0.55 : 0.48,
                                crossAxisSpacing: 16.w,
                                mainAxisSpacing: 16.h,
                              ),
                              itemCount: filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = filteredProducts[index];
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

  /// Load products: cache first, then fetch from Firestore
  Future<List<Product>> _loadProductsOfflineFirst() async {
    // Step 1: Try to load from local cache
    final cachedProducts = await LocalProductCache.loadProducts();
    if (cachedProducts.isNotEmpty) {
      debugPrint('CATALOG: Loaded ${cachedProducts.length} products from cache');
      
      // Step 2: In background, fetch from Firestore if online and cache is old
      _syncProductsInBackground();
      
      return cachedProducts;
    }

    // Step 3: If cache is empty, try to fetch from Firestore
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .limit(_kCatalogProductQueryLimit)
          .get();

      final products = snapshot.docs
          .map((doc) => Product.fromMap(doc.id, doc.data()))
          .where((p) => p.isAvailable)
          .toList();

      if (products.isNotEmpty) {
        await LocalProductCache.saveProducts(products);
        debugPrint('CATALOG: Loaded ${products.length} products from Firestore and cached');
      }

      return products;
    } catch (e) {
      debugPrint('CATALOG ERROR: Failed to fetch from Firestore: $e');
      return [];
    }
  }

  /// Sync products in background if online and cache is old
  Future<void> _syncProductsInBackground() async {
    if (!ConnectivityService().isOnline) return;

    final isValid = await LocalProductCache.isCacheValid();
    if (isValid) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .limit(_kCatalogProductQueryLimit)
          .get();

      final products = snapshot.docs
          .map((doc) => Product.fromMap(doc.id, doc.data()))
          .where((p) => p.isAvailable)
          .toList();

      if (products.isNotEmpty) {
        await LocalProductCache.saveProducts(products);
        debugPrint('CATALOG: Background sync complete - cached ${products.length} products');
        
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint('CATALOG: Background sync failed: $e');
    }
  }

  /// Extract categories from products
  List<String> _categoriesFromProducts(List<Product> products) {
    final names = <String>{};
    for (final product in products) {
      if (product.isAvailable && product.category.isNotEmpty) {
        names.add(product.category);
      }
    }
    final sorted = names.toList()..sort();
    return ['All', ...sorted];
  }

  @override
  void initState() {
    super.initState();
    ConnectivityService().startMonitoring();
  }

  @override
  void dispose() {
    ConnectivityService().stopMonitoring();
    super.dispose();
  }
}

