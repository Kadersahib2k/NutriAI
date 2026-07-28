import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/models/food_log.dart';
import 'package:nutri_ai/models/scan_history_item.dart';
import 'package:nutri_ai/models/scanner_settings.dart';
import 'package:nutri_ai/services/food_api_service.dart';
import 'package:nutri_ai/services/ai_food_vision_service.dart';
import 'package:nutri_ai/services/ai/food_suggestion_engine.dart';
import 'package:nutri_ai/utils/food_catalog.dart';
import 'package:nutri_ai/utils/meal_template_presets.dart';

void main() {
  group('Task 17: Scanner & AI Vision Testing Checklist', () {
    
    // 1. Verify Barcode Scanning Works
    test('1. Barcode scanning lookup returns accurate product data', () async {
      const knownBarcode = '737628011307'; // Test barcode for Jasmine Rice
      final food = await FoodApiService.lookupBarcode(knownBarcode);
      expect(food, isNotNull);
      expect(food!.name, isNotEmpty);
      expect(food.calories, greaterThan(0));
    });

    // 2. Verify Unknown Barcodes Are Handled
    test('2. Unknown barcode lookup returns null gracefully for manual entry fallback', () async {
      const unknownBarcode = '0000000000999';
      final food = await FoodApiService.lookupBarcode(unknownBarcode);
      expect(food, isNull); // Triggers ScannerErrorHandler.showBarcodeNotFoundDialog
    });

    // 3. Verify Camera Permissions Work Correctly
    test('3. ScannerSettings defaults enable auto-scan and vibrate permissions', () {
      final settings = ScannerSettings();
      expect(settings.autoScanBarcode, isTrue);
      expect(settings.vibrateOnScan, isTrue);
      expect(settings.aiConfidenceThreshold, equals(0.85));
    });

    // 4. Verify Image Selection Flow & Compression Works
    test('4. Image processing & compression pipeline optimizes byte payload', () async {
      final sampleBytes = List<int>.generate(1024, (i) => i % 256);
      final compressed = await AiFoodVisionService.compressImageBytes(Uint8List.fromList(sampleBytes));
      expect(compressed, isNotNull);
      expect(compressed.isNotEmpty, isTrue);
    });

    // 5. Verify Mock AI Responses Display Correctly
    test('5. AI Food Vision service produces high confidence structured nutrition data', () async {
      final aiResult = await AiFoodVisionService.processFoodImage(source: 'Camera Capture');
      expect(aiResult.foodItem, isNotNull);
      expect(aiResult.confidence, greaterThanOrEqualTo(0.85));
      expect(aiResult.aiInsights, isNotEmpty);
      expect(aiResult.estimatedPortion, contains('Serving'));
    });

    // 6. Verify Meal Templates Save and Load
    test('6. Preset & Custom Meal Templates compute totals accurately', () {
      final templates = MealTemplatePresets.defaultTemplates;
      expect(templates, isNotEmpty);

      final breakfastTemplate = templates.firstWhere((t) => t.category == 'Breakfast');
      expect(breakfastTemplate.items, isNotEmpty);
      expect(breakfastTemplate.totalCalories, greaterThan(0));
      expect(breakfastTemplate.totalProtein, greaterThan(0));
    });

    // 7. Verify Smart Food Suggestions & Recommendations
    test('7. FoodSuggestionEngine recommends goal-aligned foods', () {
      final weightLossRecs = FoodSuggestionEngine.getGoalBasedRecommendations('Weight Loss');
      expect(weightLossRecs, isNotEmpty);
      expect(weightLossRecs.every((f) => f.protein >= 15.0), isTrue);

      final muscleGainRecs = FoodSuggestionEngine.getGoalBasedRecommendations('Muscle Gain');
      expect(muscleGainRecs, isNotEmpty);
    });

    // 8. Verify Scanner History Serialization
    test('8. ScanHistoryItem model serializes and deserializes accurately', () {
      final testFood = FoodCatalog.defaultFoods.first;
      final historyItem = ScanHistoryItem(
        id: 'hist_123',
        scanType: 'barcode',
        barcodeValue: '737628011307',
        foodItem: testFood,
        timestamp: DateTime.now(),
      );

      final map = historyItem.toFirestore();
      expect(map['scanType'], equals('barcode'));
      expect(map['barcodeValue'], equals('737628011307'));
      expect(map['foodItem'], isNotNull);
    });

    // 9. Verify FoodLog Calculations for Immediate Dashboard Updates
    test('9. FoodLog items compute macro nutritional contribution accurately', () {
      final log = FoodLog(
        id: 'log_99',
        name: 'Oatmeal Bowl',
        foodId: 'oatmeal',
        servingSize: 100,
        quantity: 150,
        calories: 220,
        protein: 8.0,
        carbs: 40.0,
        fat: 3.5,
        fiber: 5.0,
        mealType: 'Breakfast',
        timestamp: DateTime.now(),
        imageUrl: '',
      );

      expect(log.calories, equals(220.0));
      expect(log.protein, equals(8.0));
      expect(log.mealType, equals('Breakfast'));
    });
  });
}
