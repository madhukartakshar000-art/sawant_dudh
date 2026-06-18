import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../models/product.dart';
import 'local_product_cache.dart';

Future<void> seedInitialProducts() async {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final CollectionReference productsRef = firestore.collection('products');

  try {
    // Check if products already exist to avoid redundant seeding
    final snapshot = await productsRef.limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      debugPrint("SYSTEM: Catalog already exists, skipping seed.");
      return;
    }
  } catch (e) {
    debugPrint("SYSTEM: Could not check existing products: $e. Skipping seed.");
    return;
  }

  final WriteBatch batch = firestore.batch();

  // Define the raw catalog
  final List<Product> initialCatalog = [
    Product(
      id: 'milk_buffalo',
      name: "Buffalo's Milk",
      category: "Milk",
      imageUrl: "assets/images/buffalo_milk.png",
      variants: [
        ProductVariant(id: '1L', label: '1 Liter', price: 70.0),
        ProductVariant(id: '500ml', label: '500 ml', price: 35.0),
      ],
    ),
    Product(
      id: 'milk_cow',
      name: "Cow's Milk",
      category: "Milk",
      imageUrl: "assets/images/cow_milk.png",
      variants: [
        ProductVariant(id: '1L', label: '1 Liter', price: 55.0),
        ProductVariant(id: '500ml', label: '500 ml', price: 28.0),
      ],
    ),
    Product(
      id: 'ghee_buffalo',
      name: "Buffalo Ghee",
      category: "Dairy",
      imageUrl: "assets/images/cow_ghee.png", // Fallback to generic ghee image
      variants: [
        ProductVariant(id: '1L', label: '1 Liter', price: 680.0),
        ProductVariant(id: '500ml', label: '500 ml', price: 340.0),
      ],
    ),
    Product(
      id: 'ghee_cow',
      name: "Cow Ghee",
      category: "Dairy",
      imageUrl: "assets/images/cow_ghee.png",
      variants: [
        ProductVariant(id: '1L', label: '1 Liter', price: 640.0),
        ProductVariant(id: '500ml', label: '500 ml', price: 320.0),
      ],
    ),
    Product(
      id: 'paneer_fresh',
      name: "Fresh Paneer",
      category: "Dairy",
      imageUrl: "assets/images/fresh_paneer.png",
      variants: [
        ProductVariant(id: '1kg', label: '1 Kg', price: 320.0),
        ProductVariant(id: '500g', label: '500 g', price: 160.0),
      ],
    ),
    Product(
      id: 'curd_standard',
      name: "Thick Curd (Dahi)",
      category: "Dairy",
      imageUrl: "assets/images/thick_curd.png",
      variants: [
        ProductVariant(id: '1kg', label: '1 Kg', price: 100.0),
        ProductVariant(id: '500g', label: '500 g', price: 50.0),
      ],
    ),
  ];

  for (var product in initialCatalog) {
    DocumentReference docRef = productsRef.doc(product.id);
    batch.set(docRef, product.toMap(), SetOptions(merge: true));
  }

  await batch.commit();
  
  // Cache products locally for offline access
  await LocalProductCache.saveProducts(initialCatalog);
  
  debugPrint("SYSTEM: Initial catalog seeded successfully.");
}
