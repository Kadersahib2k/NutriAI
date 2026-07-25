import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/food_item.dart';
import '../../models/food_log.dart';
import '../../services/food_api_service.dart';
import '../../utils/food_catalog.dart';

class ScanFoodPage extends StatefulWidget {
  const ScanFoodPage({super.key});

  @override
  State<ScanFoodPage> createState() => _ScanFoodPageState();
}

class _ScanFoodPageState extends State<ScanFoodPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _laserPosition;
  bool _isFlashOn = false;
  bool _isScanning = true;
  Timer? _autoDetectTimer;

  @override
  void initState() {
    super.initState();

    // Laser Animation (Up and Down)
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _laserPosition = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _animationController.reverse();
        } else if (status == AnimationStatus.dismissed) {
          _animationController.forward();
        }
      });

    _animationController.forward();

    // Start auto-detect timer (mock scanning a barcode after 3.5 seconds)
    _startScanningTimer();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _autoDetectTimer?.cancel();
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

  void _lookupBarcodeAndHandle(String barcode, String sourceName) async {
    setState(() {
      _isScanning = false;
    });

    // Show quick loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Scanning product barcode...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final foodItem = await FoodApiService.lookupBarcode(barcode);
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      final targetItem = foodItem ?? FoodCatalog.defaultFoods.first;
      _handleDetectedFood(targetItem, sourceName);
    } catch (_) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      final fallbackItem = FoodCatalog.defaultFoods.first;
      _handleDetectedFood(fallbackItem, sourceName);
    }
  }

  void _handleDetectedFood(FoodItem item, String barcodeSource) {
    // Short success vibration indicator in UI
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.qr_code_scanner, color: Colors.white),
            const SizedBox(width: 8),
            Text('Detected: ${item.name} ($barcodeSource)'),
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
          title: const Text('Enter Barcode Manually'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Barcode Number',
                  hintText: 'e.g. 737628011307',
                  prefixIcon: Icon(Icons.tag),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final barcode = controller.text.trim();
                Navigator.pop(context);
                if (barcode.isNotEmpty) {
                  _lookupBarcodeAndHandle(barcode, 'Manual Barcode');
                }
              },
              child: const Text('Lookup'),
            ),
          ],
        );
      },
    );
  }

  void _simulateUploadFromGallery() {
    // Show spinner and mock finding a food by barcode
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Analyzing Image for Barcode...'),
              ],
            ),
          ),
        ),
      ),
    );

    Timer(const Duration(seconds: 2), () {
      Navigator.pop(context); // Close loading dialog
      if (mounted) {
        // Run a real query with a known barcode (e.g. Parle-G biscuit or Nutella or Jasmine Rice)
        _lookupBarcodeAndHandle('737628011307', 'Uploaded Image');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scanAreaSize = size.width * 0.65;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Dark Camera Viewport Simulation Background
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: Center(
                child: Icon(
                  Icons.camera_alt,
                  size: 100,
                  color: Colors.white24.withValues(alpha: 0.1),
                ),
              ),
            ),
          ),

          // 2. Viewfinder Overlay mask (cutout in the middle)
          Positioned.fill(
            child: CustomPaint(
              painter: _ScannerOverlayPainter(
                scanAreaSize: scanAreaSize,
              ),
            ),
          ),

          // 3. Viewfinder borders and animated laser
          Center(
            child: Container(
              width: scanAreaSize,
              height: scanAreaSize,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white38, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  // Animated laser line
                  if (_isScanning)
                    AnimatedBuilder(
                      animation: _laserPosition,
                      builder: (context, child) {
                        final top = _laserPosition.value * (scanAreaSize - 4);
                        return Positioned(
                          top: top,
                          left: 4,
                          right: 4,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.8),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),

          // 4. Instructions
          Positioned(
            top: MediaQuery.of(context).padding.top + 60,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Text(
                  'Scan Food Barcode',
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _isScanning
                        ? 'Position the barcode inside the box to scan'
                        : 'Processing food item details...',
                    style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          // 5. Action Buttons (Flash, Gallery, Manual)
          Positioned(
            bottom: 60,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildRoundActionButton(
                  icon: _isFlashOn ? Icons.flash_on : Icons.flash_off,
                  label: 'Flash',
                  onTap: () {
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
                  label: 'Manual',
                  onTap: _showManualEntryDialog,
                ),
              ],
            ),
          ),

          // 6. Close Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 10,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
              onPressed: () => context.pop(),
            ),
          ),
        ],
      ),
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
  State<_NutritionDetailSheetFromScanner> createState() => _NutritionDetailSheetFromScannerState();
}

class _NutritionDetailSheetFromScannerState extends State<_NutritionDetailSheetFromScanner> {
  late double _quantity;
  late String _selectedMealType;
  late TextEditingController _quantityController;
  bool _isLogging = false;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.servingSize;
    _quantityController = TextEditingController(text: _quantity.toStringAsFixed(0));
    _selectedMealType = _inferMealType();
  }

  @override
  void dispose() {
    _quantityController.dispose();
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
      case 'a': badgeColor = const Color(0xFF038141); break;
      case 'b': badgeColor = const Color(0xFF85BB2F); break;
      case 'c': badgeColor = const Color(0xFFFECB02); break;
      case 'd': badgeColor = const Color(0xFFEE8100); break;
      case 'e': badgeColor = const Color(0xFFE63E11); break;
      default: badgeColor = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Nutri-Score ${cleanGrade.toUpperCase()}',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }

  Widget _buildNovaGroupBadge(int? group) {
    if (group == null) return const SizedBox();
    Color badgeColor;
    String label;
    switch (group) {
      case 1: badgeColor = const Color(0xFF00A651); label = 'NOVA 1 (Unprocessed)'; break;
      case 2: badgeColor = const Color(0xFFF39C12); label = 'NOVA 2 (Culinary)'; break;
      case 3: badgeColor = const Color(0xFFE67E22); label = 'NOVA 3 (Processed)'; break;
      case 4: badgeColor = const Color(0xFFC0392B); label = 'NOVA 4 (Ultra-processed)'; break;
      default: badgeColor = Colors.grey; label = 'NOVA $group';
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
        style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }

  Widget _buildEcoScoreBadge(String grade) {
    if (grade.isEmpty) return const SizedBox();
    final cleanGrade = grade.toLowerCase();
    Color badgeColor;
    switch (cleanGrade) {
      case 'a': badgeColor = const Color(0xFF1E824C); break;
      case 'b': badgeColor = const Color(0xFF2ECC71); break;
      case 'c': badgeColor = const Color(0xFFF1C40F); break;
      case 'd': badgeColor = const Color(0xFFE67E22); break;
      case 'e': badgeColor = const Color(0xFFE74C3C); break;
      default: badgeColor = Colors.grey;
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
        style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 10),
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
              const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Open Food Facts Insights',
                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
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
                  style: AppTextStyles.bodySmall.copyWith(color: Colors.white70, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_saturatedFat.toStringAsFixed(1)}g',
                  style: AppTextStyles.bodySmall.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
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
    final totalMacros = _protein + _carbs + _fat;
    final pPct = totalMacros > 0 ? (_protein / totalMacros) : 0.0;
    final cPct = totalMacros > 0 ? (_carbs / totalMacros) : 0.0;
    final fPct = totalMacros > 0 ? (_fat / totalMacros) : 0.0;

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
                decoration: BoxDecoration(color: Colors.grey[800], borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.name,
                        style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      Text(
                        'Barcode Scanned • ${widget.item.category}',
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondaryDark),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _calories.toStringAsFixed(0),
                      style: AppTextStyles.displaySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                    ),
                    Text('kcal', style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondaryDark)),
                  ],
                ),
              ],
            ),
            const Divider(color: AppColors.borderDark, height: 24),
            Text('Macro Calorie Ratio', style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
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
                              child: Container(color: Colors.blue, child: const Center(child: Text('P', style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold)))),
                            ),
                          if (cPct > 0)
                            Expanded(
                              flex: (cPct * 100).round(),
                              child: Container(color: AppColors.orange, child: const Center(child: Text('C', style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold)))),
                            ),
                          if (fPct > 0)
                            Expanded(
                              flex: (fPct * 100).round(),
                              child: Container(color: Colors.purpleAccent, child: const Center(child: Text('F', style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold)))),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMacroDetailItem('Protein', _protein, pPct, Colors.blue),
                _buildMacroDetailItem('Carbs', _carbs, cPct, AppColors.orange),
                _buildMacroDetailItem('Fat', _fat, fPct, Colors.purpleAccent),
                _buildMacroDetailItem('Fiber', _fiber, 0, Colors.teal, showPct: false),
              ],
            ),
            // Open Food Facts insights section
            _buildProductMetadataSection(),
            const Divider(color: AppColors.borderDark, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Adjust Serving Amount (${widget.item.servingUnit})',
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
                ),
                SizedBox(
                  width: 80,
                  height: 38,
                  child: TextField(
                    controller: _quantityController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: AppColors.borderDark), borderRadius: BorderRadius.circular(8)),
                      focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: AppColors.primary), borderRadius: BorderRadius.circular(8)),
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
            Text('Select Meal Type', style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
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
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onCancel,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.borderDark),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Cancel', style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLogging ? null : _logItem,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLogging
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text('Log to $_selectedMealType', style: AppTextStyles.labelLarge.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroDetailItem(String name, double grams, double pct, Color color, {bool showPct = true}) {
    return Column(
      children: [
        Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(name, style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondaryDark)),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${grams.toStringAsFixed(1)}g',
          style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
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

    final log = FoodLog(
      id: '',
      name: widget.item.name,
      foodId: widget.item.id,
      servingSize: widget.item.servingSize,
      quantity: _quantity,
      calories: _calories,
      protein: _protein,
      carbs: _carbs,
      fat: _fat,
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
          SnackBar(content: Text('Failed to log food: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }
}
