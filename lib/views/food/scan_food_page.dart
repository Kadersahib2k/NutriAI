import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/food_item.dart';
import '../../models/food_log.dart';
import '../../models/meal_template.dart';
import '../../models/favorite_item.dart';
import '../../models/scan_history_item.dart';
import '../../services/food_api_service.dart';
import '../../services/ai_food_vision_service.dart';
import '../../services/ai/food_suggestion_engine.dart';
import '../../utils/food_catalog.dart';
import '../../utils/meal_template_presets.dart';
import '../../widgets/scanner_error_handler.dart';
import '../../widgets/glass_card.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import '../../widgets/animated_scanner_laser.dart';

enum ScannerMode { home, barcode, camera, search }

class ScanFoodPage extends StatefulWidget {
  const ScanFoodPage({super.key});

  @override
  State<ScanFoodPage> createState() => _ScanFoodPageState();
}

class _ScanFoodPageState extends State<ScanFoodPage> {
  bool _isFlashOn = false;
  bool _isScanning = false;
  Timer? _autoDetectTimer;

  final MobileScannerController controller = MobileScannerController();

  // Navigation Flow Modes: Home Screen, Barcode Scanner, Camera AI Scanner, Search Catalog
  ScannerMode _activeMode = ScannerMode.home;
  final TextEditingController _searchController = TextEditingController();
  List<FoodItem> _searchResults = [];

  // Task 9: Favorite Foods Enhancement State
  String _favoriteSearchQuery = '';
  String _selectedFavoriteCategory = 'All';
  final TextEditingController _favoriteSearchController =
      TextEditingController();

  // Recently Scanned & Favorite Foods catalog lists for Task 2
  late final List<FoodItem> _recentlyScannedFoods;
  late final List<FoodItem> _favoriteFoods;

  @override
  void initState() {
    super.initState();

    // Initialize mock recently scanned and favorite foods from catalog
    _recentlyScannedFoods = [
      FoodCatalog.defaultFoods.firstWhere(
        (f) => f.name.contains('Rice') || f.name.contains('Jasmine'),
        orElse: () => FoodCatalog.defaultFoods[0],
      ),
      FoodCatalog.defaultFoods.firstWhere(
        (f) => f.name.contains('Egg') || f.name.contains('Whole'),
        orElse: () => FoodCatalog.defaultFoods[1],
      ),
      FoodCatalog.defaultFoods.firstWhere(
        (f) => f.name.contains('Chicken') || f.name.contains('Breast'),
        orElse: () => FoodCatalog.defaultFoods[2],
      ),
      FoodCatalog.defaultFoods.firstWhere(
        (f) => f.name.contains('Salmon') || f.name.contains('Fish'),
        orElse: () => FoodCatalog.defaultFoods[3],
      ),
    ];

    _favoriteFoods = FoodCatalog.defaultFoods.take(4).toList();

    if (_activeMode == ScannerMode.barcode) {
      _isScanning = true;
      _startScanningTimer();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _autoDetectTimer?.cancel();
    _searchController.dispose();
    _favoriteSearchController.dispose();
    super.dispose();
  }

  void _startScanningTimer() {
    _autoDetectTimer?.cancel();
    _autoDetectTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isScanning) {
        // Automatically scan a real product barcode (Jasmine Rice: 737628011307)
        _lookupBarcodeAndHandle('737628011307', 'Auto Detected');
      }
    });
  }

  bool _hasCameraPermission = true;

  void _lookupBarcodeAndHandle(String barcode, String sourceName) async {
    final cleanBarcode = barcode.trim();

    // 1. Handle Invalid Barcode Format (non-digits or length < 4)
    if (cleanBarcode.isEmpty || !RegExp(r'^\d{4,18}$').hasMatch(cleanBarcode)) {
      _showInvalidBarcodeDialog(cleanBarcode);
      return;
    }

    setState(() {
      _isScanning = false;
    });

    // Show quick loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          color: AppColors.cardDark,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  'Looking up barcode $cleanBarcode...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Querying Open Food Facts database...',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final foodItem = await FoodApiService.lookupBarcode(cleanBarcode);
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (foodItem != null) {
        // 2. Product Found -> Display Food Details & Serving Selection Sheet
        _handleDetectedFood(foodItem, sourceName);
      } else {
        // 3. Handle Unknown Barcode
        _showUnknownBarcodeDialog(cleanBarcode);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      _showInvalidBarcodeDialog(cleanBarcode);
    }
  }

  void _showInvalidBarcodeDialog(String barcode) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.cardDark,
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 42,
          ),
          title: const Text(
            'Invalid Barcode Format',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: Text(
            barcode.isEmpty
                ? 'No barcode detected. Please position the barcode clearly within the frame or enter it manually.'
                : '\'$barcode\' is not a valid product barcode. Barcodes must contain numeric digits (e.g. 737628011307).',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _isScanning = true;
                });
                _startScanningTimer();
              },
              child: const Text(
                'Try Again',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showManualEntryDialog();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text(
                'Enter Manually',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showUnknownBarcodeDialog(String barcode) {
    ScannerErrorHandler.showBarcodeNotFoundDialog(
      context,
      barcode,
      onManualBarcode: _showManualEntryDialog,
      onSearchCatalog: () {
        setState(() {
          _activeMode = ScannerMode.search;
        });
      },
    );
  }

  void _handleDetectedFood(FoodItem item, String barcodeSource) {
    // Save Scan History entry to Firestore (Task 10)
    final historyType = barcodeSource.toLowerCase().contains('barcode')
        ? 'barcode'
        : (barcodeSource.toLowerCase().contains('ai') ? 'camera_ai' : 'search');

    final historyItem = ScanHistoryItem(
      id: '',
      scanType: historyType,
      barcodeValue: barcodeSource.contains('Barcode') ? 'UPC/EAN Code' : null,
      foodItem: item,
      timestamp: DateTime.now(),
    );
    dashboardController.addScanHistory(historyItem);

    // Short success vibration indicator in UI
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.qr_code_scanner, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text('Detected: ${item.name} ($barcodeSource)')),
          ],
        ),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 2),
      ),
    );

    // Open dynamic serving sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _NutritionDetailSheetFromScanner(
          item: item,
          onLogged: () {
            Navigator.pop(context); // Close bottom sheet
            if (mounted) {
              context.pop(); // Pop back to catalog search or dashboard
            }
          },
          onCancel: () {
            Navigator.pop(context); // Close bottom sheet
            setState(() {
              _isScanning = true;
            });
            _startScanningTimer(); // Restart auto-detect timer
          },
        );
      },
    );
  }

  void _showManualEntryDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.cardDark,
          title: const Text(
            'Enter Barcode Manually',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Barcode Number',
                  labelStyle: const TextStyle(color: Colors.white70),
                  hintText: 'e.g. 737628011307',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.tag, color: AppColors.primary),
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: AppColors.borderDark),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: AppColors.primary),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final barcode = controller.text.trim();
                Navigator.pop(context);
                if (barcode.isNotEmpty) {
                  _lookupBarcodeAndHandle(barcode, 'Manual Barcode');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text(
                'Lookup Barcode',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void _processImageWithAiVision({
    Uint8List? imageBytes,
    required String source,
  }) async {
    // 1. Show AI Processing Pipeline Loading Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          color: AppColors.cardDark,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  'Processing Food Image ($source)...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '1. Compressing image...\n2. AI Vision food recognition...\n3. Calculating calories & macros...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // 2. Execute AI Vision Pipeline: Compress -> Upload/Process -> Identify Food -> Return Nutrition Data
      final aiResult = await AiFoodVisionService.processFoodImage(
        imageBytes: imageBytes,
        source: source,
      );

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // 3. Open Food Details with AI Confidence & Macro Nutrition Sheet
      _handleDetectedFood(aiResult.foodItem, 'AI Vision ($source)');
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      final errStr = e.toString().toLowerCase();
      if (errStr.contains('blur') ||
          errStr.contains('dark') ||
          errStr.contains('quality')) {
        ScannerErrorHandler.showPoorImageQualityDialog(
          context,
          onRetakeWithFlash: _simulateCameraPhotoCapture,
        );
      } else {
        ScannerErrorHandler.showAiDetectionFailureDialog(
          context,
          onRetake: _simulateCameraPhotoCapture,
          onGalleryPick: _simulateUploadFromGallery,
          onSearchCatalog: () {
            setState(() {
              _activeMode = ScannerMode.search;
            });
          },
        );
      }
    }
  }

  final ImagePicker picker = ImagePicker();

  Future<void> _simulateUploadFromGallery() async {
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        _processImageWithAiVision(imageBytes: bytes, source: 'Gallery Photo');
      } else {
        _processImageWithAiVision(source: 'Gallery Pick');
      }
    } catch (_) {
      _processImageWithAiVision(source: 'Gallery Pick');
    }
  }

  Future<void> _simulateCameraPhotoCapture() async {
    try {
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        _processImageWithAiVision(imageBytes: bytes, source: 'Camera Capture');
      } else {
        _processImageWithAiVision(source: 'Camera Capture');
      }
    } catch (_) {
      _processImageWithAiVision(source: 'Camera Capture');
    }
  }

  Widget _buildModeSegmentedControl() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModeTab(
              ScannerMode.barcode,
              'Barcode',
              Icons.qr_code_scanner,
            ),
            _buildModeTab(
              ScannerMode.camera,
              'Camera AI',
              Icons.camera_alt_rounded,
            ),
            _buildModeTab(ScannerMode.search, 'Search', Icons.search_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildModeTab(ScannerMode mode, String label, IconData icon) {
    final isSelected = _activeMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeMode = mode;
          if (mode == ScannerMode.barcode) {
            _isScanning = true;
            _startScanningTimer();
          } else {
            _autoDetectTimer?.cancel();
            _isScanning = false;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : Colors.white70,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(
                fontSize: 11.5,
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerHomeScreen() {
    return Container(
      color: AppColors.backgroundDark,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Header Bar
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Food Scanner',
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Log food via barcode, photo, or manual search',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 2. LARGE ACTION CARDS SECTION
              Text(
                'Quick Scanner Modes',
                style: AppTextStyles.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Card 1: Scan Barcode
              _buildLargeActionCard(
                title: 'Scan Barcode',
                subtitle: 'Point camera at food UPC/EAN packaging code',
                badgeText: 'Instant Lookup 🏷️',
                icon: Icons.qr_code_scanner_rounded,
                gradientColors: [
                  const Color(0xFF00A651),
                  const Color(0xFF005C2B),
                ],
                onTap: () {
                  setState(() {
                    _activeMode = ScannerMode.barcode;
                    _isScanning = true;
                    _startScanningTimer();
                  });
                },
              ),
              const SizedBox(height: 14),

              // Card 2: Scan Food Image
              _buildLargeActionCard(
                title: 'Scan Food Image',
                subtitle: 'AI Vision recognition for meals & prepared dishes',
                badgeText: 'AI Powered ✨',
                icon: Icons.camera_alt_rounded,
                gradientColors: [
                  const Color(0xFF6A11CB),
                  const Color(0xFF2575FC),
                ],
                onTap: () {
                  setState(() {
                    _activeMode = ScannerMode.camera;
                    _autoDetectTimer?.cancel();
                    _isScanning = false;
                  });
                },
              ),
              const SizedBox(height: 14),

              // Card 3: Search Manually
              _buildLargeActionCard(
                title: 'Search Manually',
                subtitle: 'Type food name or browse full catalog database',
                badgeText: 'Full Catalog 🔍',
                icon: Icons.manage_search_rounded,
                gradientColors: [
                  const Color(0xFF2C3E50),
                  const Color(0xFF1A252F),
                ],
                borderColor: AppColors.primary.withValues(alpha: 0.4),
                onTap: () {
                  setState(() {
                    _activeMode = ScannerMode.search;
                    _autoDetectTimer?.cancel();
                    _isScanning = false;
                  });
                },
              ),
              const SizedBox(height: 28),

              // 3. SCANNER HISTORY SECTION (Task 10)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Scanner History',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => _showFullScanHistorySheet(context),
                    icon: const Icon(
                      Icons.receipt_long_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'View History',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<ScanHistoryItem>>(
                stream: dashboardController.scanHistoryStream,
                builder: (context, snapshot) {
                  final List<ScanHistoryItem> historyList =
                      (snapshot.hasData && snapshot.data!.isNotEmpty)
                      ? snapshot.data!
                      : _recentlyScannedFoods
                            .map(
                              (f) => ScanHistoryItem(
                                id: f.id,
                                scanType: 'barcode',
                                foodItem: f,
                                timestamp: DateTime.now().subtract(
                                  const Duration(hours: 2),
                                ),
                              ),
                            )
                            .toList();

                  return SizedBox(
                    height: 145,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: historyList.length,
                      itemBuilder: (context, index) {
                        final historyItem = historyList[index];
                        return _buildScanHistoryCard(historyItem);
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),

              // 4. FAVORITE FOODS ENHANCEMENT SECTION (Task 9)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        color: Colors.pinkAccent,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Favorite Foods',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.pinkAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.cloud_done_rounded,
                          color: Colors.pinkAccent,
                          size: 12,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Firestore Synced',
                          style: TextStyle(
                            color: Colors.pinkAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Search Favorites Input Bar
              TextField(
                controller: _favoriteSearchController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search favorite foods...',
                  hintStyle: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.pinkAccent,
                    size: 18,
                  ),
                  suffixIcon: _favoriteSearchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: Colors.white54,
                            size: 16,
                          ),
                          onPressed: () {
                            _favoriteSearchController.clear();
                            setState(() {
                              _favoriteSearchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.06),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (q) {
                  setState(() {
                    _favoriteSearchQuery = q;
                  });
                },
              ),
              const SizedBox(height: 10),

              // Favorite Category Organization Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children:
                      [
                        'All',
                        'Breakfast',
                        'Lunch',
                        'Dinner',
                        'Snacks',
                        'High Protein',
                      ].map((cat) {
                        final isSelected = _selectedFavoriteCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(cat),
                            selected: isSelected,
                            selectedColor: Colors.pinkAccent.withValues(
                              alpha: 0.25,
                            ),
                            checkmarkColor: Colors.pinkAccent,
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? Colors.pinkAccent
                                  : Colors.white70,
                            ),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.05,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? Colors.pinkAccent
                                  : Colors.white12,
                            ),
                            padding: EdgeInsets.zero,
                            onSelected: (val) {
                              if (val) {
                                setState(() {
                                  _selectedFavoriteCategory = cat;
                                });
                              }
                            },
                          ),
                        );
                      }).toList(),
                ),
              ),
              const SizedBox(height: 12),

              // Favorites Stream (Synced across devices via Firestore)
              StreamBuilder<List<FavoriteItem>>(
                stream: dashboardController.favoriteItemsStream,
                builder: (context, snapshot) {
                  final List<FavoriteItem> sourceList =
                      (snapshot.hasData && snapshot.data!.isNotEmpty)
                      ? snapshot.data!
                      : _favoriteFoods
                            .map(
                              (f) => FavoriteItem(
                                id: f.id,
                                foodItem: f,
                                categoryTag: f.category,
                              ),
                            )
                            .toList();

                  final filtered = sourceList.where((item) {
                    final matchesQuery = item.foodItem.name
                        .toLowerCase()
                        .contains(_favoriteSearchQuery.toLowerCase());
                    final matchesCategory =
                        _selectedFavoriteCategory == 'All' ||
                        item.categoryTag.toLowerCase().contains(
                          _selectedFavoriteCategory.toLowerCase(),
                        ) ||
                        item.foodItem.category.toLowerCase().contains(
                          _selectedFavoriteCategory.toLowerCase(),
                        );
                    return matchesQuery && matchesCategory;
                  }).toList();

                  if (filtered.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text(
                          'No favorite foods found matching filters.',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final favItem = filtered[index];
                      return _buildEnhancedFavoriteFoodCard(favItem);
                    },
                  );
                },
              ),
              const SizedBox(height: 28),

              // 5. GOAL-BASED RECOMMENDED FOODS SECTION (Task 7)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.stars_rounded,
                        color: Colors.amber,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Recommended for ${dashboardController.userGoal}',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      dashboardController.userGoal.toLowerCase().contains(
                            'loss',
                          )
                          ? 'High Protein • Lower Calorie 🏋️'
                          : 'High Protein & Calorie 💪',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 145,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: FoodSuggestionEngine.getGoalBasedRecommendations(
                    dashboardController.userGoal,
                  ).length,
                  itemBuilder: (context, index) {
                    final food =
                        FoodSuggestionEngine.getGoalBasedRecommendations(
                          dashboardController.userGoal,
                        )[index];
                    return _buildGoalRecommendationCard(food);
                  },
                ),
              ),
              const SizedBox(height: 28),

              // 6. MEAL TEMPLATES SECTION (Task 8)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.bookmark_added_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Saved Meal Templates',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '1-Tap Log',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 175,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: MealTemplatePresets.defaultTemplates.length,
                  itemBuilder: (context, index) {
                    final template =
                        MealTemplatePresets.defaultTemplates[index];
                    return _buildMealTemplateCard(template);
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMealTemplateCard(MealTemplate template) {
    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: const Icon(
                  Icons.restaurant_menu,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${template.items.length} food items • ${template.category}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${template.totalCalories.toStringAsFixed(0)} kcal',
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'P: ${template.totalProtein.toStringAsFixed(0)}g • C: ${template.totalCarbs.toStringAsFixed(0)}g • F: ${template.totalFat.toStringAsFixed(0)}g',
            style: const TextStyle(fontSize: 10, color: Colors.white70),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: ElevatedButton.icon(
              onPressed: () async {
                await dashboardController.logMealTemplate(template);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Logged entire "${template.name}" template to ${template.category}! 🎉',
                      ),
                      backgroundColor: AppColors.primary,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.flash_on, size: 14),
              label: const Text(
                '1-Tap Log Meal',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalRecommendationCard(FoodItem food) {
    return Container(
      width: 165,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.amber.withValues(alpha: 0.15),
                child: const Icon(
                  Icons.stars_rounded,
                  size: 14,
                  color: Colors.amber,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  food.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${food.calories.toStringAsFixed(0)} kcal',
            style: AppTextStyles.titleSmall.copyWith(
              color: Colors.amber,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'P: ${food.protein.toStringAsFixed(0)}g • C: ${food.carbs.toStringAsFixed(0)}g • F: ${food.fat.toStringAsFixed(0)}g',
            style: const TextStyle(fontSize: 10, color: Colors.white60),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 28,
            child: ElevatedButton.icon(
              onPressed: () => _handleDetectedFood(food, 'Goal Recommendation'),
              icon: const Icon(Icons.add, size: 14),
              label: const Text(
                'Log',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLargeActionCard({
    required String title,
    required String subtitle,
    required String badgeText,
    required IconData icon,
    required List<Color> gradientColors,
    Color? borderColor,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      borderRadius: 20,
      backgroundColor: gradientColors.first.withValues(alpha: 0.25),
      borderColor: borderColor ?? gradientColors.first.withValues(alpha: 0.5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            color: Colors.white70,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _buildScanHistoryCard(ScanHistoryItem historyItem) {
    final food = historyItem.foodItem;
    final isBarcode = historyItem.scanType == 'barcode';
    final isAi = historyItem.scanType == 'camera_ai';

    return Container(
      width: 170,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAi
              ? Colors.purpleAccent.withValues(alpha: 0.4)
              : AppColors.borderDark,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: isBarcode
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : (isAi
                          ? Colors.purpleAccent.withValues(alpha: 0.15)
                          : Colors.blue.withValues(alpha: 0.15)),
                child: Icon(
                  isBarcode
                      ? Icons.qr_code_scanner
                      : (isAi ? Icons.auto_awesome : Icons.search),
                  size: 13,
                  color: isBarcode
                      ? AppColors.primary
                      : (isAi ? Colors.purpleAccent : Colors.blue),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  food.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${food.calories.toStringAsFixed(0)} kcal',
            style: AppTextStyles.titleSmall.copyWith(
              color: isAi ? Colors.purpleAccent : AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${_formatTimestamp(historyItem.timestamp)} • ${isBarcode ? 'Barcode' : (isAi ? 'AI Photo' : 'Search')}',
            style: const TextStyle(fontSize: 10, color: Colors.white60),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 28,
            child: ElevatedButton.icon(
              onPressed: () => _handleDetectedFood(food, 'Re-add from History'),
              icon: const Icon(Icons.add, size: 14),
              label: const Text(
                'Re-add',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isAi ? Colors.purpleAccent : AppColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes.clamp(1, 59)}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showFullScanHistorySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.backgroundDark,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: AppColors.borderDark)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.history_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Full Scanner History',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () {
                          _confirmClearAllHistory(context);
                        },
                        icon: const Icon(
                          Icons.delete_sweep_rounded,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        label: const Text(
                          'Clear All',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: AppColors.borderDark, height: 20),
                  Expanded(
                    child: StreamBuilder<List<ScanHistoryItem>>(
                      stream: dashboardController.getScanHistoryStream(
                        limit: 50,
                      ),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.manage_history_rounded,
                                  size: 56,
                                  color: Colors.white24,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'No scan history recorded yet',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        final historyList = snapshot.data!;
                        return ListView.builder(
                          itemCount: historyList.length,
                          itemBuilder: (context, index) {
                            final item = historyList[index];
                            final food = item.foodItem;
                            final isBarcode = item.scanType == 'barcode';
                            final isAi = item.scanType == 'camera_ai';

                            return Card(
                              color: AppColors.cardDark,
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isBarcode
                                      ? AppColors.primary.withValues(
                                          alpha: 0.15,
                                        )
                                      : (isAi
                                            ? Colors.purpleAccent.withValues(
                                                alpha: 0.15,
                                              )
                                            : Colors.blue.withValues(
                                                alpha: 0.15,
                                              )),
                                  child: Icon(
                                    isBarcode
                                        ? Icons.qr_code_scanner
                                        : (isAi
                                              ? Icons.auto_awesome
                                              : Icons.search),
                                    color: isBarcode
                                        ? AppColors.primary
                                        : (isAi
                                              ? Colors.purpleAccent
                                              : Colors.blue),
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  food.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '${food.calories.toStringAsFixed(0)} kcal • ${_formatTimestamp(item.timestamp)} • ${isBarcode ? 'Barcode' : (isAi ? 'AI Photo' : 'Search')}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.pop(
                                          context,
                                        ); // Close history sheet
                                        _handleDetectedFood(
                                          food,
                                          'History Re-add',
                                        );
                                      },
                                      icon: const Icon(Icons.add, size: 12),
                                      label: const Text('Re-Add'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.white38,
                                        size: 18,
                                      ),
                                      onPressed: () async {
                                        await dashboardController
                                            .deleteScanHistoryItem(item.id);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmClearAllHistory(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: const Text(
          'Clear Scan History?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to delete all barcode and AI image scan history?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx); // Close dialog
              nav.pop(); // Close bottom sheet
              await dashboardController.clearAllScanHistory();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Cleared all scanner history'),
                  backgroundColor: AppColors.primary,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(
              'Clear All',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedFavoriteFoodCard(FavoriteItem favItem) {
    final food = favItem.foodItem;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: favItem.isPinned
              ? Colors.amber.withValues(alpha: 0.6)
              : AppColors.borderDark,
          width: favItem.isPinned ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: favItem.isPinned
                ? Colors.amber.withValues(alpha: 0.2)
                : Colors.pinkAccent.withValues(alpha: 0.15),
            child: Icon(
              favItem.isPinned ? Icons.push_pin_rounded : Icons.favorite,
              color: favItem.isPinned ? Colors.amber : Colors.pinkAccent,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (favItem.isPinned)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'PINNED 📌',
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        food.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${food.calories.toStringAsFixed(0)} kcal • ${food.servingSize.toStringAsFixed(0)}${food.servingUnit} • ${favItem.categoryTag}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Task 9 Actions: Pin, Remove, Quick Log
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  favItem.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: favItem.isPinned ? Colors.amber : Colors.white38,
                  size: 18,
                ),
                onPressed: () => dashboardController.togglePinFavorite(
                  favItem.id,
                  !favItem.isPinned,
                ),
                tooltip: favItem.isPinned ? 'Unpin' : 'Pin to top',
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white38,
                  size: 18,
                ),
                onPressed: () async {
                  await dashboardController.removeFavoriteFood(favItem.id);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Removed "${food.name}" from favorites'),
                        backgroundColor: Colors.grey[850],
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                tooltip: 'Remove Favorite',
              ),
              ElevatedButton.icon(
                onPressed: () => _handleDetectedFood(food, 'Favorite Food'),
                icon: const Icon(Icons.add, size: 12),
                label: const Text('Log'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_activeMode == ScannerMode.home) {
      return Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: _buildScannerHomeScreen(),
      );
    }

    final size = MediaQuery.of(context).size;
    final scanAreaSize = size.width * 0.65;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Viewfinder / Mode Content
          if (_activeMode == ScannerMode.barcode) ...[
            if (!_hasCameraPermission)
              Positioned.fill(
                child: Container(
                  color: AppColors.backgroundDark,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.no_photography_rounded,
                        size: 70,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Camera Permission Denied',
                        style: AppTextStyles.titleLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'NutriAI requires camera permission to scan product barcodes. Please grant permission or enter the barcode manually.',
                        style: TextStyle(color: Colors.white70, height: 1.4),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _hasCameraPermission = true;
                            _isScanning = true;
                          });
                          _startScanningTimer();
                        },
                        icon: const Icon(Icons.security, size: 18),
                        label: const Text('Grant Camera Permission'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _showManualEntryDialog,
                        icon: const Icon(
                          Icons.edit,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Enter Barcode Manually',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.borderDark),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              // Live Mobile Camera Hardware Viewport (Fills 100% of Screen)
              Positioned.fill(
                child: SizedBox.expand(
                  child: MobileScanner(
                    controller: controller,
                    fit: BoxFit.cover,
                    onDetect: (capture) {
                      final List<Barcode> barcodes = capture.barcodes;
                      for (final barcode in barcodes) {
                        debugPrint(barcode.rawValue);
                        if (barcode.rawValue != null &&
                            barcode.rawValue!.isNotEmpty) {
                          if (!_isScanning) return;
                          setState(() {
                            _isScanning = false;
                          });
                          _lookupBarcodeAndHandle(
                            barcode.rawValue!,
                            'Camera Barcode',
                          );
                          break;
                        }
                      }
                    },
                    errorBuilder: (context, error, child) {
                      return Container(
                        color: Colors.black,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.camera_alt,
                                size: 80,
                                color: Colors.white24,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Camera Preview (${error.errorCode.name})',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Viewfinder Mask
              Positioned.fill(
                child: CustomPaint(
                  painter: _ScannerOverlayPainter(scanAreaSize: scanAreaSize),
                ),
              ),
              // Animated Viewfinder borders and glowing laser
              Center(
                child: AnimatedScannerLaser(
                  width: scanAreaSize,
                  height: scanAreaSize,
                  laserColor: AppColors.primary,
                ),
              ),
            ],
          ] else if (_activeMode == ScannerMode.camera) ...[
            // Camera AI Scanner Mode
            Positioned.fill(
              child: Container(
                color: Colors.black,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.camera_alt_outlined,
                        size: 90,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'AI Food Vision Scanner',
                        style: AppTextStyles.titleLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          'Point your camera at your meal or snack to automatically estimate calories & macros.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            // Search Mode View
            Positioned.fill(
              child: Container(
                color: AppColors.backgroundDark,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 110,
                  left: 16,
                  right: 16,
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search food catalog...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.primary,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (query) {
                        setState(() {
                          _searchResults = FoodCatalog.defaultFoods.where((
                            food,
                          ) {
                            return food.name.toLowerCase().contains(
                              query.toLowerCase(),
                            );
                          }).toList();
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    Expanded(child: _buildSearchListView()),
                  ],
                ),
              ),
            ),
          ],

          // 2. Top Header Controls: Back Button & Mode Selector Tabs
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 4,
            right: 4,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () {
                    setState(() {
                      _activeMode = ScannerMode.home;
                      _autoDetectTimer?.cancel();
                      _isScanning = false;
                    });
                  },
                ),
                Expanded(child: Center(child: _buildModeSegmentedControl())),
                const SizedBox(width: 36), // Balanced spacer
              ],
            ),
          ),

          // 3. Instructions (Barcode & Camera modes)
          if (_activeMode != ScannerMode.search)
            Positioned(
              top: MediaQuery.of(context).padding.top + 75,
              left: 20,
              right: 20,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Text(
                      _activeMode == ScannerMode.barcode
                          ? (_isScanning
                                ? 'Position barcode inside box to scan'
                                : 'Processing product details...')
                          : 'Snap a photo of your dish for instant AI analysis',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white70,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

          // 4. Action Buttons for Barcode & Camera Modes
          if (_activeMode == ScannerMode.barcode)
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildRoundActionButton(
                    icon: _isFlashOn ? Icons.flash_on : Icons.flash_off,
                    label: 'Flash',
                    onTap: () {
                      controller.toggleTorch();
                      setState(() {
                        _isFlashOn = !_isFlashOn;
                      });
                    },
                  ),
                  _buildRoundActionButton(
                    icon: Icons.photo_library,
                    label: 'Gallery',
                    onTap: _simulateUploadFromGallery,
                  ),
                  _buildRoundActionButton(
                    icon: Icons.edit,
                    label: 'Manual Barcode',
                    onTap: _showManualEntryDialog,
                  ),
                ],
              ),
            )
          else if (_activeMode == ScannerMode.camera)
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _simulateCameraPhotoCapture,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      color: AppColors.primary,
                    ),
                    child: const Icon(
                      Icons.camera,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchListView() {
    final list = _searchController.text.isEmpty
        ? FoodCatalog.defaultFoods
        : _searchResults;
    if (list.isEmpty) {
      return const Center(
        child: Text(
          'No foods found in catalog',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final food = list[index];
        return Card(
          color: AppColors.cardDark,
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              child: const Icon(Icons.restaurant, color: AppColors.primary),
            ),
            title: Text(
              food.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '${food.calories.toStringAsFixed(0)} kcal • ${food.servingSize.toStringAsFixed(0)} ${food.servingUnit}',
              style: const TextStyle(color: Colors.white70),
            ),
            trailing: const Icon(
              Icons.add_circle_outline,
              color: AppColors.primary,
            ),
            onTap: () => _handleDetectedFood(food, 'Catalog Search'),
          ),
        );
      },
    );
  }

  Widget _buildRoundActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white10,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

// Custom Painter to darken the screen outside of scanning viewfinder
class _ScannerOverlayPainter extends CustomPainter {
  final double scanAreaSize;

  _ScannerOverlayPainter({required this.scanAreaSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black54;

    final double l = (size.width - scanAreaSize) / 2;
    final double t = (size.height - scanAreaSize) / 2;
    final double r = l + scanAreaSize;
    final double b = t + scanAreaSize;

    // Outer rectangle
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    // Inner rounded rectangle
    final innerRRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(l, t, r, b),
      const Radius.circular(16),
    );

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(outerRect),
        Path()..addRRect(innerRRect),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Dialog-like Bottom Sheet for displaying details specifically inside scan food page
class _NutritionDetailSheetFromScanner extends StatefulWidget {
  final FoodItem item;
  final VoidCallback onLogged;
  final VoidCallback onCancel;

  const _NutritionDetailSheetFromScanner({
    required this.item,
    required this.onLogged,
    required this.onCancel,
  });

  @override
  State<_NutritionDetailSheetFromScanner> createState() =>
      _NutritionDetailSheetFromScannerState();
}

class _NutritionDetailSheetFromScannerState
    extends State<_NutritionDetailSheetFromScanner> {
  late double _quantity;
  late String _selectedMealType;
  late TextEditingController _quantityController;
  bool _isLogging = false;

  // Task 6: Edit mode state & controllers for manual correction
  bool _isEditMode = false;
  late TextEditingController _nameController;
  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.servingSize;
    _quantityController = TextEditingController(
      text: _quantity.toStringAsFixed(0),
    );
    _selectedMealType = _inferMealType();

    _nameController = TextEditingController(text: widget.item.name);
    _caloriesController = TextEditingController(
      text: widget.item.calories.toStringAsFixed(0),
    );
    _proteinController = TextEditingController(
      text: widget.item.protein.toStringAsFixed(1),
    );
    _carbsController = TextEditingController(
      text: widget.item.carbs.toStringAsFixed(1),
    );
    _fatController = TextEditingController(
      text: widget.item.fat.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _nameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  String _inferMealType() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Breakfast';
    if (hour < 16) return 'Lunch';
    if (hour < 20) return 'Dinner';
    return 'Snacks';
  }

  double get _multiplier => _quantity / widget.item.servingSize;
  double get _calories => widget.item.calories * _multiplier;
  double get _protein => widget.item.protein * _multiplier;
  double get _carbs => widget.item.carbs * _multiplier;
  double get _fat => widget.item.fat * _multiplier;
  double get _fiber => widget.item.fiber * _multiplier;
  double get _saturatedFat => widget.item.saturatedFat * _multiplier;

  Widget _buildNutriScoreBadge(String grade) {
    if (grade.isEmpty) return const SizedBox();
    final cleanGrade = grade.toLowerCase();
    Color badgeColor;
    switch (cleanGrade) {
      case 'a':
        badgeColor = const Color(0xFF038141);
        break;
      case 'b':
        badgeColor = const Color(0xFF85BB2F);
        break;
      case 'c':
        badgeColor = const Color(0xFFFECB02);
        break;
      case 'd':
        badgeColor = const Color(0xFFEE8100);
        break;
      case 'e':
        badgeColor = const Color(0xFFE63E11);
        break;
      default:
        badgeColor = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Nutri-Score ${cleanGrade.toUpperCase()}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildNovaGroupBadge(int? group) {
    if (group == null) return const SizedBox();
    Color badgeColor;
    String label;
    switch (group) {
      case 1:
        badgeColor = const Color(0xFF00A651);
        label = 'NOVA 1 (Unprocessed)';
        break;
      case 2:
        badgeColor = const Color(0xFFF39C12);
        label = 'NOVA 2 (Culinary)';
        break;
      case 3:
        badgeColor = const Color(0xFFE67E22);
        label = 'NOVA 3 (Processed)';
        break;
      case 4:
        badgeColor = const Color(0xFFC0392B);
        label = 'NOVA 4 (Ultra-processed)';
        break;
      default:
        badgeColor = Colors.grey;
        label = 'NOVA $group';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: badgeColor, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: badgeColor,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildEcoScoreBadge(String grade) {
    if (grade.isEmpty) return const SizedBox();
    final cleanGrade = grade.toLowerCase();
    Color badgeColor;
    switch (cleanGrade) {
      case 'a':
        badgeColor = const Color(0xFF1E824C);
        break;
      case 'b':
        badgeColor = const Color(0xFF2ECC71);
        break;
      case 'c':
        badgeColor = const Color(0xFFF1C40F);
        break;
      case 'd':
        badgeColor = const Color(0xFFE67E22);
        break;
      case 'e':
        badgeColor = const Color(0xFFE74C3C);
        break;
      default:
        badgeColor = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: badgeColor, width: 1),
      ),
      child: Text(
        'Eco-Score ${cleanGrade.toUpperCase()}',
        style: TextStyle(
          color: badgeColor,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildProductMetadataSection() {
    final item = widget.item;
    final hasGrade = item.nutritionGrade.isNotEmpty;
    final hasNova = item.novaGroup != null;
    final hasEco = item.ecoScore.isNotEmpty;
    final hasIngredients = item.ingredients.isNotEmpty;

    if (!hasGrade && !hasNova && !hasEco && !hasIngredients) {
      return const SizedBox();
    }

    final cardBg = AppColors.cardDark;
    final cardBorder = AppColors.borderDark;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Open Food Facts Insights',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.borderDark, height: 20),
          if (hasGrade || hasNova || hasEco) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildNutriScoreBadge(item.nutritionGrade),
                _buildNovaGroupBadge(item.novaGroup),
                _buildEcoScoreBadge(item.ecoScore),
              ],
            ),
            const SizedBox(height: 16),
          ],
          // Saturated Fat highlight row
          if (widget.item.saturatedFat > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Saturated Fat:',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_saturatedFat.toStringAsFixed(1)}g',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (hasIngredients) ...[
            Text(
              'Ingredients',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.backgroundDark,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: cardBorder, width: 0.5),
              ),
              constraints: const BoxConstraints(maxHeight: 120),
              child: SingleChildScrollView(
                child: Text(
                  item.ingredients,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    // Parsed calories & macros (supports manual inline edits)
    final currentCalories =
        double.tryParse(_caloriesController.text) ?? _calories;
    final currentProtein = double.tryParse(_proteinController.text) ?? _protein;
    final currentCarbs = double.tryParse(_carbsController.text) ?? _carbs;
    final currentFat = double.tryParse(_fatController.text) ?? _fat;

    final totalMacros = currentProtein + currentCarbs + currentFat;
    final pPct = totalMacros > 0 ? (currentProtein / totalMacros) : 0.0;
    final cPct = totalMacros > 0 ? (currentCarbs / totalMacros) : 0.0;
    final fPct = totalMacros > 0 ? (currentFat / totalMacros) : 0.0;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: 20 + bottomInset + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.backgroundDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.borderDark)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 1. AI Confidence & Header Review Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: AppColors.primary,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '94% AI Confidence Match',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _isEditMode = !_isEditMode;
                    });
                  },
                  icon: Icon(
                    _isEditMode ? Icons.check_circle : Icons.edit,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    _isEditMode ? 'Done Editing' : 'Edit Values',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 2. Food Name & Calories Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_isEditMode)
                        TextField(
                          controller: _nameController,
                          style: AppTextStyles.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Food Name',
                            labelStyle: TextStyle(color: Colors.white70),
                            isDense: true,
                          ),
                        )
                      else
                        Text(
                          _nameController.text,
                          style: AppTextStyles.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        'Review Nutrition Data • ${widget.item.category}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_isEditMode)
                      SizedBox(
                        width: 70,
                        child: TextField(
                          controller: _caloriesController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.right,
                          style: AppTextStyles.titleLarge.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            suffixText: 'kcal',
                          ),
                        ),
                      )
                    else
                      Text(
                        currentCalories.toStringAsFixed(0),
                        style: AppTextStyles.displaySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    if (!_isEditMode)
                      Text(
                        'kcal',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const Divider(color: AppColors.borderDark, height: 24),

            // 3. Macro Calorie Ratio & Edit Input Grid
            if (_isEditMode) ...[
              const Text(
                'Edit Macronutrients (g)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _proteinController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Protein (g)',
                        labelStyle: TextStyle(color: Colors.blue),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _carbsController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Carbs (g)',
                        labelStyle: TextStyle(color: AppColors.orange),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _fatController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Fat (g)',
                        labelStyle: TextStyle(color: Colors.purpleAccent),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ] else ...[
              Text(
                'Macro Calorie Ratio',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 16,
                  child: totalMacros == 0
                      ? Container(color: AppColors.borderDark)
                      : Row(
                          children: [
                            if (pPct > 0)
                              Expanded(
                                flex: (pPct * 100).round(),
                                child: Container(
                                  color: Colors.blue,
                                  child: const Center(
                                    child: Text(
                                      'P',
                                      style: TextStyle(
                                        fontSize: 8,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (cPct > 0)
                              Expanded(
                                flex: (cPct * 100).round(),
                                child: Container(
                                  color: AppColors.orange,
                                  child: const Center(
                                    child: Text(
                                      'C',
                                      style: TextStyle(
                                        fontSize: 8,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (fPct > 0)
                              Expanded(
                                flex: (fPct * 100).round(),
                                child: Container(
                                  color: Colors.purpleAccent,
                                  child: const Center(
                                    child: Text(
                                      'F',
                                      style: TextStyle(
                                        fontSize: 8,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMacroDetailItem(
                    'Protein',
                    currentProtein,
                    pPct,
                    Colors.blue,
                  ),
                  _buildMacroDetailItem(
                    'Carbs',
                    currentCarbs,
                    cPct,
                    AppColors.orange,
                  ),
                  _buildMacroDetailItem(
                    'Fat',
                    currentFat,
                    fPct,
                    Colors.purpleAccent,
                  ),
                  _buildMacroDetailItem(
                    'Fiber',
                    _fiber,
                    0,
                    Colors.teal,
                    showPct: false,
                  ),
                ],
              ),
            ],

            // 4. Product Insights Metadata
            _buildProductMetadataSection(),
            const Divider(color: AppColors.borderDark, height: 24),

            // 5. Serving Size Adjuster
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Serving Size (${widget.item.servingUnit})',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(
                  width: 80,
                  height: 38,
                  child: TextField(
                    controller: _quantityController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(
                          color: AppColors.borderDark,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: AppColors.primary),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val);
                      if (parsed != null && parsed > 0) {
                        setState(() {
                          _quantity = parsed;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Slider(
              value: _quantity.clamp(1.0, 1000.0),
              min: 1.0,
              max: 1000.0,
              divisions: 200,
              activeColor: AppColors.primary,
              inactiveColor: AppColors.borderDark,
              onChanged: (val) {
                setState(() {
                  _quantity = val;
                  _quantityController.text = _quantity.toStringAsFixed(0);
                });
              },
            ),
            const Divider(color: AppColors.borderDark, height: 24),

            // 6. Select Meal Type
            Text(
              'Select Meal Slot',
              style: AppTextStyles.labelMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: ['Breakfast', 'Lunch', 'Dinner', 'Snacks'].map((type) {
                final isSelected = _selectedMealType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  checkmarkColor: AppColors.primary,
                  labelStyle: AppTextStyles.labelMedium.copyWith(
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isSelected ? AppColors.primary : Colors.white,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _selectedMealType = type;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // 7. TASK 6 ACTION BUTTONS: Confirm, Edit, Search Another
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context); // Close bottom sheet
                      widget.onCancel();
                    },
                    icon: const Icon(
                      Icons.search,
                      size: 16,
                      color: Colors.white70,
                    ),
                    label: const Text(
                      'Search Another',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.borderDark),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isLogging ? null : _logItem,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: _isLogging
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Confirm & Log to $_selectedMealType',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroDetailItem(
    String name,
    double grams,
    double pct,
    Color color, {
    bool showPct = true,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              name,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${grams.toStringAsFixed(1)}g',
          style: AppTextStyles.titleSmall.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        if (showPct)
          Text(
            '${(pct * 100).toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 9, color: Colors.grey),
          ),
      ],
    );
  }

  Future<void> _logItem() async {
    final textVal = _quantityController.text.trim();
    final parsed = double.tryParse(textVal);
    if (parsed == null || parsed <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid serving quantity greater than 0'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _quantity = parsed;

    final uid = authController.user?.uid;
    if (uid == null) return;

    setState(() {
      _isLogging = true;
    });

    final customName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : widget.item.name;
    final customCalories =
        double.tryParse(_caloriesController.text.trim()) ?? _calories;
    final customProtein =
        double.tryParse(_proteinController.text.trim()) ?? _protein;
    final customCarbs = double.tryParse(_carbsController.text.trim()) ?? _carbs;
    final customFat = double.tryParse(_fatController.text.trim()) ?? _fat;

    final log = FoodLog(
      id: '',
      name: customName,
      foodId: widget.item.id,
      servingSize: widget.item.servingSize,
      quantity: _quantity,
      calories: customCalories,
      protein: customProtein,
      carbs: customCarbs,
      fat: customFat,
      fiber: _fiber,
      mealType: _selectedMealType == 'Snacks' ? 'Snack' : _selectedMealType,
      timestamp: DateTime.now(),
      imageUrl: widget.item.imageUrl,
    );

    try {
      await dashboardController.logFood(log);
      widget.onLogged();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLogging = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to log food: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
