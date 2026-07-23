import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/food_item.dart';
import '../utils/food_catalog.dart';

class FoodApiService {
  FoodApiService._();

  // In-memory cache for queries: query string -> search results
  static final Map<String, List<FoodItem>> _searchCache = {};

  // Cache expiry in-memory: store timestamp of when the query was cached
  static final Map<String, DateTime> _cacheTimestamps = {};

  // In-memory cache for individual food details by ID
  static final Map<String, FoodItem> _foodCache = {};

  // Time-to-live for cache entries (e.g., 30 minutes)
  static const Duration _cacheTtl = Duration(minutes: 30);

  /// Search foods dynamically from the free Open Food Facts API (localized for India) with pagination support.
  static Future<List<FoodItem>> searchFoods(
    String query, {
    String? category,
    int page = 1,
  }) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      return [];
    }

    final cacheKey = '$cleanQuery:${category ?? 'all'}:page_$page';

    // Check cache
    if (_searchCache.containsKey(cacheKey)) {
      final timestamp = _cacheTimestamps[cacheKey];
      if (timestamp != null &&
          DateTime.now().difference(timestamp) < _cacheTtl) {
        debugPrint('Returning cached results for query: $cacheKey');
        return _searchCache[cacheKey]!;
      } else {
        // Expired
        _searchCache.remove(cacheKey);
        _cacheTimestamps.remove(cacheKey);
      }
    }

    final url = Uri.parse(
      'https://in.openfoodfacts.org/cgi/search.pl?search_terms=${Uri.encodeComponent(query)}&search_simple=1&action=process&json=1&page_size=25&page=$page',
    );

    try {
      debugPrint('Fetching foods from Open Food Facts: $url');
      final response = await http
          .get(
            url,
            headers: {'User-Agent': 'NutriAI - Flutter App - Version 1.0'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        if (response.statusCode >= 500) {
          throw HttpException(
            'Food Database server error (Status: ${response.statusCode}). Please try again later.',
          );
        } else if (response.statusCode == 404) {
          throw const HttpException(
            'Food Database service endpoint not found.',
          );
        } else {
          throw HttpException(
            'Failed to connect to Food Database (Status: ${response.statusCode}).',
          );
        }
      }

      final data = json.decode(response.body);
      final List<dynamic> productsJson = data['products'] ?? [];

      final List<FoodItem> items = [];
      for (final item in productsJson) {
        try {
          final code = item['code']?.toString() ?? '';
          if (code.isEmpty) continue;

          final name =
              item['product_name']?.toString() ??
              item['product_name_en']?.toString() ??
              'Unknown Food';
          final brand = item['brands']?.toString() ?? '';

          final servingSizeStr = item['serving_size']?.toString() ?? '100g';
          double servingSize = 100.0;
          String servingUnit = 'g';
          final match = RegExp(
            r'(\d+(?:\.\d+)?)\s*([a-zA-Z]+)',
          ).firstMatch(servingSizeStr);
          if (match != null) {
            servingSize = double.tryParse(match.group(1) ?? '') ?? 100.0;
            servingUnit = match.group(2) ?? 'g';
          }

          final nutriments = item['nutriments'] as Map<String, dynamic>? ?? {};

          // Open Food Facts provides nutrient values per 100g.
          final calories =
              (nutriments['energy-kcal_100g'] as num?)?.toDouble() ??
              ((nutriments['energy_100g'] as num?)?.toDouble() ?? 0.0) / 4.184;
          final protein =
              (nutriments['proteins_100g'] as num?)?.toDouble() ?? 0.0;
          final fat = (nutriments['fat_100g'] as num?)?.toDouble() ?? 0.0;
          final carbs =
              (nutriments['carbohydrates_100g'] as num?)?.toDouble() ?? 0.0;
          final fiber = (nutriments['fiber_100g'] as num?)?.toDouble() ?? 0.0;
          final sugar = (nutriments['sugars_100g'] as num?)?.toDouble() ?? 0.0;

          // Sodium is in grams, model expects milligrams
          final sodiumG =
              (nutriments['sodium_100g'] as num?)?.toDouble() ?? 0.0;
          final sodium = sodiumG * 1000.0;

          // Potassium is in grams, model expects milligrams
          final potassiumG =
              (nutriments['potassium_100g'] as num?)?.toDouble() ?? 0.0;
          final potassium = potassiumG * 1000.0;

          final imageUrl =
              item['image_front_url']?.toString() ??
              item['image_url']?.toString() ??
              '';

          final baseFood = FoodItem(
            id: 'off_$code',
            name: _capitalizeFully(name),
            brand: brand.isNotEmpty
                ? _capitalizeFully(brand)
                : 'Open Food Reference',
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            fiber: fiber,
            sugar: sugar,
            sodium: sodium,
            potassium: potassium,
            servingSize: servingSize,
            servingUnit: servingUnit,
            category: 'Other',
            imageUrl: imageUrl,
          );

          final enrichedFood = FoodCatalog.enrichFoodItem(baseFood);

          // Cache individual detail lookups
          _foodCache[enrichedFood.id] = enrichedFood;

          items.add(enrichedFood);
        } catch (e) {
          debugPrint('Error parsing Open Food Facts product: $e');
        }
      }

      // Filter locally by category if needed
      List<FoodItem> filteredItems = items;
      if (category != null && category != 'All') {
        final categoryLower = category.toLowerCase();
        filteredItems = items.where((food) {
          final foodCat = food.category.toLowerCase();
          if (categoryLower == 'fruits' && foodCat == 'fruit') return true;
          if (categoryLower == 'vegetables' && foodCat == 'vegetable')
            return true;
          if (categoryLower == 'drinks' && foodCat == 'beverage') return true;
          return foodCat == categoryLower ||
              food.category.replaceAll(' ', '').toLowerCase() ==
                  categoryLower.replaceAll(' ', '');
        }).toList();
      }

      // Store in cache
      _searchCache[cacheKey] = filteredItems;
      _cacheTimestamps[cacheKey] = DateTime.now();

      return filteredItems;
    } on SocketException catch (e) {
      debugPrint('Network error in searchFoods: $e');
      throw const SocketException(
        'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException catch (e) {
      debugPrint('Timeout error in searchFoods: $e');
      throw TimeoutException(
        'Connection timed out. The server is taking too long to respond. Please try again.',
      );
    } catch (e) {
      debugPrint('Open Food Facts Error: $e');
      rethrow;
    }
  }

  /// Retrieve a food item by ID directly from the details cache.
  static FoodItem? getCachedFood(String id) {
    return _foodCache[id];
  }

  /// Capitalize first letter of each word helper
  static String _capitalizeFully(String str) {
    if (str.isEmpty) return str;
    return str
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  /// Clear all cache manually if needed
  static void clearCache() {
    _searchCache.clear();
    _cacheTimestamps.clear();
    _foodCache.clear();
  }
}
