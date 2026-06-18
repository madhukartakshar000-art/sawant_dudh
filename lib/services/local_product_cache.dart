import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';

class LocalProductCache {
  static const String _cacheKey = 'product_catalog_cache';
  static const String _timestampKey = 'catalog_cache_timestamp';
  static const Duration _cacheDuration = Duration(hours: 24);

  /// Save products to local cache
  static Future<void> saveProducts(List<Product> products) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = products.map((p) => jsonEncode(p.toMap())).toList();
      await prefs.setStringList(_cacheKey, jsonList);
      await prefs.setInt(_timestampKey, DateTime.now().millisecondsSinceEpoch);
      debugPrint('CACHE: Saved ${products.length} products locally');
    } catch (e) {
      debugPrint('CACHE ERROR: Failed to save products: $e');
    }
  }

  /// Load products from local cache
  static Future<List<Product>> loadProducts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_cacheKey);
      
      if (jsonList == null || jsonList.isEmpty) {
        debugPrint('CACHE: No cached products found');
        return [];
      }

      final products = jsonList
          .map((json) {
            try {
              final data = jsonDecode(json) as Map<String, dynamic>;
              return Product.fromMap(data['id'], data);
            } catch (e) {
              debugPrint('CACHE: Error parsing product: $e');
              return null;
            }
          })
          .whereType<Product>()
          .toList();

      debugPrint('CACHE: Loaded ${products.length} products from local cache');
      return products;
    } catch (e) {
      debugPrint('CACHE ERROR: Failed to load products: $e');
      return [];
    }
  }

  /// Check if cache is still valid
  static Future<bool> isCacheValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getInt(_timestampKey);
      
      if (timestamp == null) return false;
      
      final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final isValid = DateTime.now().difference(cacheTime) < _cacheDuration;
      
      debugPrint('CACHE: Cache valid: $isValid');
      return isValid;
    } catch (e) {
      debugPrint('CACHE ERROR: Failed to check cache validity: $e');
      return false;
    }
  }

  /// Clear cache
  static Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_timestampKey);
      debugPrint('CACHE: Cleared product cache');
    } catch (e) {
      debugPrint('CACHE ERROR: Failed to clear cache: $e');
    }
  }

  /// Get cache age in minutes
  static Future<int?> getCacheAgeMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getInt(_timestampKey);
      
      if (timestamp == null) return null;
      
      final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      return DateTime.now().difference(cacheTime).inMinutes;
    } catch (e) {
      return null;
    }
  }
}
