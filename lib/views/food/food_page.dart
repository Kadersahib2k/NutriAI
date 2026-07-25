import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/food_item.dart';
import '../../models/food_log.dart';
import '../../repositories/food_repository.dart';
import '../../services/food_api_service.dart';
import '../../utils/food_catalog.dart';
import '../../widgets/app_bottom_nav_bar.dart';

class FoodPage extends StatefulWidget {
  final String? defaultMealType;

  const FoodPage({
    super.key,
    this.defaultMealType,
  });

  @override
  State<FoodPage> createState() => _FoodPageState();
}

class CategoryItem {
  final String name;
  final IconData icon;
  final Color color;
  
  CategoryItem(this.name, this.icon, this.color);
}

class _FoodPageState extends State<FoodPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FoodRepository _foodRepository = FoodRepository();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  String _selectedCategory = 'All';
  List<FoodItem> _searchResults = [];
  List<FoodItem> _customFoods = [];
  
  // Recent Searches & Favorites state
  List<String> _recentSearches = [];
  List<FoodItem> _favoriteFoods = [];
  Set<String> _favoriteIds = {};
  StreamSubscription? _favoritesSubscription;

  // Search debouncing and state flags
  Timer? _debounceTimer;
  bool _isSearchingLoading = false;
  String? _searchError;

  // Custom Food Form Keys & Controllers
  final _formKey = GlobalKey<FormState>();
  final _customNameController = TextEditingController();
  final _customCaloriesController = TextEditingController();
  final _customProteinController = TextEditingController();
  final _customCarbsController = TextEditingController();
  final _customFatController = TextEditingController();
  final _customFiberController = TextEditingController();
  final _customServingSizeController = TextEditingController(text: '100');
  String _customServingUnit = 'g';
  String _customCategory = 'Protein';
  bool _saveToLibrary = true;

  // Visual popular categories
  final List<CategoryItem> _popularCategories = [
    CategoryItem('Fruits', Icons.apple_rounded, Colors.redAccent),
    CategoryItem('Vegetables', Icons.grass_rounded, Colors.teal),
    CategoryItem('Dairy', Icons.egg_alt_rounded, Colors.brown),
    CategoryItem('Protein', Icons.fitness_center_rounded, Colors.blue),
    CategoryItem('Fast Food', Icons.fastfood_rounded, Colors.orange),
    CategoryItem('Snacks', Icons.cookie_rounded, Colors.amber),
    CategoryItem('Drinks', Icons.local_drink_rounded, Colors.lightBlue),
  ];



  final List<String> _categories = [
    'Protein',
    'Fruit',
    'Vegetable',
    'Grain',
    'Dairy',
    'Snack',
    'Beverage',
    'Fast Food',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCustomFoods();
    _loadRecentSearches();
    _subscribeToFavorites();
    _performSearch();
    
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _favoritesSubscription?.cancel();
    _debounceTimer?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    _customNameController.dispose();
    _customCaloriesController.dispose();
    _customProteinController.dispose();
    _customCarbsController.dispose();
    _customFatController.dispose();
    _customFiberController.dispose();
    _customServingSizeController.dispose();
    super.dispose();
  }

  // --- SEARCH DEBOUNCE LISTENER ---
  void _onSearchChanged() {
    final text = _searchController.text;
    if (text == _searchQuery) return;

    // Immediately trigger loading state when user starts typing a non-empty string
    setState(() {
      _isSearchingLoading = text.isNotEmpty;
      _searchError = null;
    });

    if (_debounceTimer?.isActive ?? false) _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _searchQuery = text;
          _performSearch();
        });
      }
    });
  }

  // --- RECENT SEARCHES UTILS ---
  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _recentSearches = prefs.getStringList('recent_searches') ?? [];
    });
  }

  Future<void> _saveSearchQuery(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> searches = prefs.getStringList('recent_searches') ?? [];
    searches.remove(cleanQuery); // Remove duplicate to move it to top
    searches.insert(0, cleanQuery);
    if (searches.length > 10) {
      searches = searches.sublist(0, 10);
    }

    setState(() {
      _recentSearches = searches;
    });
    await prefs.setStringList('recent_searches', searches);
  }

  Future<void> _clearRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('recent_searches');
    setState(() {
      _recentSearches = [];
    });
  }

  // --- FAVORITES UTILS ---
  void _subscribeToFavorites() {
    final uid = authController.user?.uid;
    if (uid == null) return;

    _favoritesSubscription = _foodRepository.getFavoriteFoods(uid).listen((favs) {
      setState(() {
        _favoriteFoods = favs;
        _favoriteIds = favs.map((f) => f.id).toSet();
      });
    }, onError: (e) {
      debugPrint('Error listening to favorites: $e');
    });
  }

  Future<void> _toggleFavorite(FoodItem item) async {
    final uid = authController.user?.uid;
    if (uid == null) return;

    final isFav = _favoriteIds.contains(item.id);
    try {
      await _foodRepository.toggleFavoriteFood(uid, item, !isFav);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(!isFav ? 'Added ${item.name} to favorites!' : 'Removed ${item.name} from favorites'),
          duration: const Duration(seconds: 1),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
    }
  }

  // --- RECOMMENDED FOODS LOGIC ---
  List<FoodItem> _getRecommendations() {
    final List<FoodItem> list = [];
    final targetProtein = dashboardController.targetProtein;
    final consumedProtein = dashboardController.consumedProtein;
    final targetFiber = dashboardController.targetFiber;
    final consumedFiber = dashboardController.consumedFiber;
    final remainingCalories = dashboardController.remainingCalories;

    // 1. High Protein Gap recommendation
    if (targetProtein - consumedProtein > 20) {
      final chicken = FoodCatalog.defaultFoods.firstWhere(
        (f) => f.id == 'chicken_breast',
        orElse: () => FoodCatalog.defaultFoods[0],
      );
      final yogurt = FoodCatalog.defaultFoods.firstWhere(
        (f) => f.id == 'greek_yogurt_plain',
        orElse: () => FoodCatalog.defaultFoods[0],
      );
      list.add(chicken);
      list.add(yogurt);
    }
    
    // 2. High Fiber Gap recommendation
    if (targetFiber - consumedFiber > 5) {
      final sweetPotato = FoodCatalog.defaultFoods.firstWhere(
        (f) => f.id == 'sweet_potato_baked',
        orElse: () => FoodCatalog.defaultFoods[0],
      );
      final apple = FoodCatalog.defaultFoods.firstWhere(
        (f) => f.id == 'apple',
        orElse: () => FoodCatalog.defaultFoods[0],
      );
      list.add(sweetPotato);
      list.add(apple);
    }
    
    // 3. Low Calorie fill foods
    if (remainingCalories < 400 && remainingCalories > 0) {
      final cucumber = FoodCatalog.defaultFoods.firstWhere(
        (f) => f.id == 'cucumber',
        orElse: () => FoodCatalog.defaultFoods[0],
      );
      final berries = FoodCatalog.defaultFoods.firstWhere(
        (f) => f.id == 'blueberries',
        orElse: () => FoodCatalog.defaultFoods[0],
      );
      list.add(cucumber);
      list.add(berries);
    }
    
    // Remove duplicates
    final seen = <String>{};
    final uniqueList = list.where((item) => seen.add(item.id)).toList();
    
    // Fallbacks if list is too small
    if (uniqueList.length < 3) {
      final defaults = ['salmon', 'almonds', 'banana'];
      for (final id in defaults) {
        if (!seen.contains(id)) {
          final fItem = FoodCatalog.defaultFoods.firstWhere(
            (f) => f.id == id,
            orElse: () => FoodCatalog.defaultFoods[0],
          );
          uniqueList.add(fItem);
          seen.add(id);
        }
      }
    }
    
    return uniqueList.take(3).toList();
  }

  // --- DATA CATALOG UTILS ---
  Future<void> _loadCustomFoods() async {
    final uid = authController.user?.uid;
    if (uid == null) return;

    try {
      final custom = await _foodRepository.getCustomFoods(uid);
      setState(() {
        _customFoods = custom;
        _performSearch();
      });
    } catch (e) {
      debugPrint('Error loading custom foods: $e');
    }
  }

  void _performSearch() async {
    final currentQuery = _searchQuery.trim();
    
    setState(() {
      _isSearchingLoading = true;
      _searchError = null;
    });

    try {
      // 1. If query is empty, load from presets/custom foods
      if (currentQuery.isEmpty) {
        List<FoodItem> results = [];
        if (_selectedCategory == 'Custom') {
          results = _customFoods;
        } else {
          // Start with default preset foods
          List<FoodItem> source = FoodCatalog.defaultFoods;
          if (_selectedCategory != 'All') {
            final categoryLower = _selectedCategory.toLowerCase();
            source = FoodCatalog.defaultFoods.where((food) {
              final foodCat = food.category.toLowerCase();
              if (categoryLower == 'fruits' && foodCat == 'fruit') return true;
              if (categoryLower == 'vegetables' && foodCat == 'vegetable') return true;
              if (categoryLower == 'drinks' && foodCat == 'beverage') return true;
              return foodCat == categoryLower || food.category.replaceAll(' ', '').toLowerCase() == categoryLower.replaceAll(' ', '');
            }).toList();
          }
          
          results = source;
          
          // Merge custom foods if 'All' is selected
          if (_selectedCategory == 'All') {
            results = [...results, ..._customFoods];
          }
        }

        if (!mounted) return;
        setState(() {
          _searchResults = results.take(25).toList();
          _isSearchingLoading = false;
        });
        return;
      }

      // 2. If query is NOT empty, search custom foods and/or API
      List<FoodItem> results = [];
      
      if (_selectedCategory == 'Custom') {
        // Only search custom foods
        results = _customFoods.where((food) {
          return food.name.toLowerCase().contains(currentQuery.toLowerCase()) || 
                 food.brand.toLowerCase().contains(currentQuery.toLowerCase());
        }).toList();
      } else {
        // Fetch from API
        final apiResults = await FoodApiService.searchFoods(currentQuery, category: _selectedCategory);
        results = apiResults;

        // If category is 'All', also check local custom foods
        if (_selectedCategory == 'All') {
          final matchedCustom = _customFoods.where((food) {
            return food.name.toLowerCase().contains(currentQuery.toLowerCase()) || 
                   food.brand.toLowerCase().contains(currentQuery.toLowerCase());
          }).toList();
          results = [...results, ...matchedCustom];
        }
      }

      if (!mounted) return;
      setState(() {
        _searchResults = results.take(25).toList();
        _isSearchingLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.toString().replaceAll('Exception: ', '');
        _isSearchingLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Food & Nutrition'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          labelStyle: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Search Catalog', icon: Icon(Icons.search_rounded)),
            Tab(text: 'Create Custom Food', icon: Icon(Icons.add_box_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSearchTab(isDark),
          _buildCustomTab(isDark),
        ],
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/food'),
    );
  }

  // --- TAB 1: SEARCH FOODS ---
  Widget _buildSearchTab(bool isDark) {
    final bool isEmptyQuery = _searchQuery.isEmpty;
    final bool isFilteredAll = _selectedCategory == 'All';
    final bool showHomeDashboard = isEmptyQuery && isFilteredAll;

    final showRecent = _recentSearches.isNotEmpty;
    final showFavorites = _favoriteFoods.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // 1. Daily Nutrition Overview
        ListenableBuilder(
          listenable: dashboardController,
          builder: (context, child) => _buildDailyNutritionOverview(isDark),
        ),

        // 2. Search Bar
        _buildSearchInput(isDark),

        // If showHomeDashboard is true, render the Food Home Screen layout
        if (showHomeDashboard) ...[
          // Recent Searches Section
          if (showRecent) _buildRecentSearchesSection(isDark),

          // Favorite Foods Section
          if (showFavorites) _buildFavoriteFoodsSection(isDark),

          // Popular Categories Grid Section
          _buildPopularCategoriesGrid(isDark),

          // Recommended Foods Section
          _buildRecommendedFoodsSection(isDark),
        ] else ...[
          // Standard filtered list view
          _buildCategoryFilterRow(isDark),

          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedCategory == 'Custom'
                      ? 'Your Custom Foods'
                      : '$_selectedCategory Foods',
                  style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                if (!isEmptyQuery || !isFilteredAll)
                  TextButton.icon(
                    icon: const Icon(Icons.close, size: 14),
                    label: const Text('Clear Filters', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      setState(() {
                        _selectedCategory = 'All';
                        _searchController.clear();
                        _searchQuery = '';
                        _performSearch();
                      });
                    },
                  ),
              ],
            ),
          ),

          if (_isSearchingLoading)
            _buildSearchShimmerList(isDark)
          else if (_searchError != null)
            _buildSearchErrorState(isDark)
          else if (_searchResults.isEmpty)
            _buildEmptyState(isDark)
          else
            ..._searchResults.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: _buildFoodItemCard(item, isDark),
                )),
        ],
      ],
    );
  }

  Widget _buildSearchInput(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search foods (e.g. Apple, Chicken...)',
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? AppColors.cardDark : Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15.0),
            borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15.0),
            borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15.0),
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 1.5,
            ),
          ),
        ),
        onSubmitted: (val) {
          if (val.trim().isNotEmpty) {
            _saveSearchQuery(val);
          }
        },
      ),
    );
  }

  // Active Category Pills (only shown when in filter mode)
  Widget _buildCategoryFilterRow(bool isDark) {
    final List<String> pillNames = ['All', ..._popularCategories.map((c) => c.name), 'Custom'];
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        itemCount: pillNames.length,
        itemBuilder: (context, index) {
          final cat = pillNames[index];
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 6.0),
            child: FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (val) {
                setState(() {
                  _selectedCategory = cat;
                  _performSearch();
                });
              },
              selectedColor: AppColors.primary.withValues(alpha: 0.2),
              checkmarkColor: AppColors.primary,
              labelStyle: AppTextStyles.labelMedium.copyWith(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? AppColors.primary
                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
              ),
              backgroundColor: isDark ? AppColors.cardDark : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.primary
                      : (isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Visual Category Grid
  Widget _buildPopularCategoriesGrid(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Text(
            'Popular Categories',
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.3,
          ),
          itemCount: _popularCategories.length,
          itemBuilder: (context, index) {
            final cat = _popularCategories[index];
            return Card(
              elevation: 0,
              color: isDark ? AppColors.cardDark : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedCategory = cat.name;
                    _performSearch();
                  });
                },
                borderRadius: BorderRadius.circular(15),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(cat.icon, color: cat.color, size: 20),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat.name,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentSearchesSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Searches',
                style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold),
              ),
              GestureDetector(
                onTap: _clearRecentSearches,
                child: const Text(
                  'Clear All',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            itemCount: _recentSearches.length,
            itemBuilder: (context, index) {
              final query = _recentSearches[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ActionChip(
                  label: Text(query),
                  labelStyle: AppTextStyles.labelSmall.copyWith(
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  backgroundColor: isDark ? AppColors.cardDark : Colors.grey[200],
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  onPressed: () {
                    setState(() {
                      _searchController.text = query;
                      _searchQuery = query;
                      _performSearch();
                    });
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildFavoriteFoodsSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: Text(
            'Favorite Foods',
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            itemCount: _favoriteFoods.length,
            itemBuilder: (context, index) {
              final item = _favoriteFoods[index];
              return Container(
                width: 140,
                margin: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: InkWell(
                  onTap: () => _showNutritionDetailsBottomSheet(item, isDark),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.name,
                          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.calories.toStringAsFixed(0)} kcal',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'P:${item.protein.toStringAsFixed(0)}g C:${item.carbs.toStringAsFixed(0)}g',
                          style: const TextStyle(fontSize: 9, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildRecommendedFoodsSection(bool isDark) {
    final recommendations = _getRecommendations();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Row(
            children: [
              const Icon(Icons.bolt, color: AppColors.primary, size: 20),
              const SizedBox(width: 6),
              Text(
                'Recommended Foods',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          itemCount: recommendations.length,
          itemBuilder: (context, index) {
            final item = recommendations[index];
            return _buildRecommendedFoodCard(item, isDark);
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildRecommendedFoodCard(FoodItem item, bool isDark) {
    final isFav = _favoriteIds.contains(item.id);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      elevation: 0,
      color: isDark ? AppColors.cardDark : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: IconButton(
          icon: Icon(
            isFav ? Icons.star_rounded : Icons.star_border_rounded,
            color: isFav ? Colors.amber : (isDark ? Colors.grey : Colors.black38),
          ),
          onPressed: () => _toggleFavorite(item),
        ),
        title: Text(
          item.brand.isNotEmpty ? '${item.name} (${item.brand})' : item.name,
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'P: ${item.protein.toStringAsFixed(0)}g  C: ${item.carbs.toStringAsFixed(0)}g  F: ${item.fat.toStringAsFixed(0)}g  Fi: ${item.fiber.toStringAsFixed(0)}g',
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.calories.toStringAsFixed(0),
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'kcal',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
        onTap: () {
          if (_searchQuery.trim().isNotEmpty) {
            _saveSearchQuery(_searchQuery);
          }
          _showNutritionDetailsBottomSheet(item, isDark);
        },
      ),
    );
  }

  // --- LOADING SHIMMER LIST ---
  Widget _buildSearchShimmerList(bool isDark) {
    final shimmerColor = isDark ? Colors.grey[850]! : Colors.grey[300]!;
    return Column(
      children: List.generate(
        3,
        (index) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          height: 80,
          decoration: BoxDecoration(
            color: shimmerColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              Container(width: 24, height: 24, decoration: BoxDecoration(color: shimmerColor, shape: BoxShape.circle)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 120, height: 14, color: shimmerColor),
                    const SizedBox(height: 8),
                    Container(width: 180, height: 10, color: shimmerColor),
                  ],
                ),
              ),
              Container(width: 40, height: 20, color: shimmerColor),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }

  // --- ERROR DISPLAY PANEL ---
  Widget _buildSearchErrorState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 48),
            const SizedBox(height: 12),
            Text(
              'Search Failed',
              style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              _searchError ?? 'Something went wrong while searching.',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh, size: 16, color: Colors.white),
              label: const Text('Try Again', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                _performSearch();
              },
            ),
          ],
        ),
      ),
    );
  }

  // Redesigned Daily Nutrition Overview Dashboard Widget
  Widget _buildDailyNutritionOverview(bool isDark) {
    final double target = dashboardController.targetCalories;
    final double consumed = dashboardController.consumedCalories;
    final double remaining = target - consumed;
    final double progress = target > 0 ? (consumed / target) : 0.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Nutrition Overview',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (remaining >= 0 ? AppColors.primary : AppColors.error).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  remaining >= 0 ? 'On Track' : 'Over Budget',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: remaining >= 0 ? AppColors.primary : AppColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Radial Gauge for Calories
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: CircularProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      strokeWidth: 9,
                      backgroundColor: isDark ? AppColors.borderDark : Colors.grey[200],
                      color: progress > 1.0 ? AppColors.error : AppColors.primary,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(progress * 100).toStringAsFixed(0)}%',
                        style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Cal Target',
                        style: TextStyle(
                          fontSize: 9,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 24),
              // Calorie details list
              Expanded(
                child: Column(
                  children: [
                    _buildNutritionOverviewRow(
                      'Daily Target',
                      '${target.toStringAsFixed(0)} kcal',
                      isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      Icons.gps_fixed,
                    ),
                    const Divider(height: 10),
                    _buildNutritionOverviewRow(
                      'Consumed',
                      '${consumed.toStringAsFixed(0)} kcal',
                      AppColors.primary,
                      Icons.restaurant,
                    ),
                    const Divider(height: 10),
                    _buildNutritionOverviewRow(
                      'Remaining',
                      '${remaining.toStringAsFixed(0)} kcal',
                      remaining >= 0 ? AppColors.info : AppColors.error,
                      Icons.hourglass_empty,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          // Macros Progress indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNutritionOverviewMacro(
                'Carbs',
                dashboardController.consumedCarbs,
                dashboardController.targetCarbs,
                AppColors.orange,
                isDark,
              ),
              _buildNutritionOverviewMacro(
                'Protein',
                dashboardController.consumedProtein,
                dashboardController.targetProtein,
                AppColors.primary,
                isDark,
              ),
              _buildNutritionOverviewMacro(
                'Fat',
                dashboardController.consumedFat,
                dashboardController.targetFat,
                Colors.purpleAccent,
                isDark,
              ),
              _buildNutritionOverviewMacro(
                'Fiber',
                dashboardController.consumedFiber,
                dashboardController.targetFiber,
                Colors.teal,
                isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionOverviewRow(String label, String value, Color color, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value, style: AppTextStyles.labelLarge.copyWith(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildNutritionOverviewMacro(String label, double consumed, double target, Color color, bool isDark) {
    final progress = target > 0 ? (consumed / target) : 0.0;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.labelSmall.copyWith(fontSize: 10)),
            const SizedBox(height: 2),
            Text(
              '${consumed.toStringAsFixed(0)}g / ${target.toStringAsFixed(0)}g',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                backgroundColor: isDark ? AppColors.borderDark : Colors.grey[200],
                color: color,
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.no_meals_rounded,
              size: 64,
              color: isDark ? AppColors.borderDark : Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No Food Items Found',
              style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedCategory == 'Custom'
                  ? 'You haven\'t saved any custom foods yet. Create one in the "Create Custom Food" tab!'
                  : 'Try typing a different keyword or view another category.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodItemCard(FoodItem item, bool isDark) {
    final bool isCustom = item.id.startsWith('custom_') || !_isDefaultFood(item.id);
    final bool isFav = _favoriteIds.contains(item.id);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: IconButton(
          icon: Icon(
            isFav ? Icons.star_rounded : Icons.star_border_rounded,
            color: isFav ? Colors.amber : (isDark ? Colors.grey : Colors.black38),
          ),
          onPressed: () => _toggleFavorite(item),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.brand.isNotEmpty ? '${item.name} (${item.brand})' : item.name,
                style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (isCustom)
              Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Custom',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Serving: ${item.servingSize.toStringAsFixed(0)}${item.servingUnit} • ${item.category}',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 6),
            // Macro badges
            Row(
              children: [
                _buildMacroBadge('P', '${item.protein.toStringAsFixed(1)}g', Colors.blue),
                const SizedBox(width: 8),
                _buildMacroBadge('C', '${item.carbs.toStringAsFixed(1)}g', AppColors.orange),
                const SizedBox(width: 8),
                _buildMacroBadge('F', '${item.fat.toStringAsFixed(1)}g', Colors.purpleAccent),
                if (item.fiber > 0) ...[
                  const SizedBox(width: 8),
                  _buildMacroBadge('Fi', '${item.fiber.toStringAsFixed(1)}g', Colors.teal),
                ],
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              item.calories.toStringAsFixed(0),
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            Text(
              'kcal',
              style: AppTextStyles.labelSmall.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
        onTap: () {
          if (_searchQuery.trim().isNotEmpty) {
            _saveSearchQuery(_searchQuery);
          }
          _showNutritionDetailsBottomSheet(item, isDark);
        },
      ),
    );
  }

  bool _isDefaultFood(String id) {
    return FoodCatalog.defaultFoods.any((f) => f.id == id);
  }

  Widget _buildMacroBadge(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  // --- TAB 2: CREATE CUSTOM FOOD ---
  Widget _buildCustomTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create & Log Custom Food',
              style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Input nutrition facts for a custom food item. You can save it to your library to search for it again anytime.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 20),

            // Food Name
            TextFormField(
              controller: _customNameController,
              decoration: const InputDecoration(
                labelText: 'Food Name *',
                prefixIcon: Icon(Icons.restaurant_menu),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter food name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Category & Serving Size Row
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    value: _customCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _customCategory = val;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _customServingSizeController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Serving Size',
                    ),
                    validator: (val) {
                      if (val == null || double.tryParse(val) == null || double.parse(val) <= 0) {
                        return 'Invalid size';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _customServingUnit,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      contentPadding: EdgeInsets.symmetric(horizontal: 8),
                    ),
                    items: ['g', 'ml', 'piece', 'cup', 'oz']
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _customServingUnit = val;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Calories & Protein
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _customCaloriesController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Calories (kcal) *',
                      suffixText: 'kcal',
                    ),
                    validator: (val) {
                      if (val == null || double.tryParse(val) == null || double.parse(val) < 0) {
                        return 'Required >= 0';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _customProteinController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Protein (g)',
                      suffixText: 'g',
                    ),
                    validator: (val) => _validateMacro(val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Carbs & Fat
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _customCarbsController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Carbs (g)',
                      suffixText: 'g',
                    ),
                    validator: (val) => _validateMacro(val),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _customFatController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Fat (g)',
                      suffixText: 'g',
                    ),
                    validator: (val) => _validateMacro(val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Fiber
            TextFormField(
              controller: _customFiberController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Dietary Fiber (g)',
                suffixText: 'g',
              ),
              validator: (val) => _validateMacro(val),
            ),
            const SizedBox(height: 16),

            // Save to Library Checkbox
            CheckboxListTile(
              title: const Text('Save to my food library'),
              subtitle: Text(
                'Make this food searchable in your catalog in the future.',
                style: TextStyle(fontSize: 11, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
              ),
              value: _saveToLibrary,
              activeColor: AppColors.primary,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _saveToLibrary = val;
                  });
                }
              },
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 24),

            // Action Buttons
            ElevatedButton(
              onPressed: () => _handleCreateCustomFood(isDark),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                'Log Custom Food',
                style: AppTextStyles.labelLarge.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateMacro(String? val) {
    if (val == null || val.trim().isEmpty) return null;
    final parsed = double.tryParse(val);
    if (parsed == null || parsed < 0) {
      return 'Must be >= 0';
    }
    return null;
  }

  Future<void> _handleCreateCustomFood(bool isDark) async {
    if (!_formKey.currentState!.validate()) return;

    final uid = authController.user?.uid;
    if (uid == null) return;

    final name = _customNameController.text.trim();
    final calories = double.parse(_customCaloriesController.text);
    final protein = double.tryParse(_customProteinController.text) ?? 0.0;
    final carbs = double.tryParse(_customCarbsController.text) ?? 0.0;
    final fat = double.tryParse(_customFatController.text) ?? 0.0;
    final fiber = double.tryParse(_customFiberController.text) ?? 0.0;
    final servingSize = double.parse(_customServingSizeController.text);

    final newFoodItem = FoodItem(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      servingSize: servingSize,
      servingUnit: _customServingUnit,
      category: _customCategory,
    );

    try {
      // 1. If user checked save to library, add to Firestore custom library
      if (_saveToLibrary) {
        // Query custom foods and check for duplicates by name
        final existingCustoms = await _foodRepository.getCustomFoods(uid);
        final isDuplicate = existingCustoms.any((existing) => existing.name.toLowerCase() == name.toLowerCase());
        if (isDuplicate) {
          throw Exception('A food item named "$name" already exists in your library.');
        }
        await _foodRepository.addCustomFood(uid, newFoodItem);
        // Refresh local custom library list
        await _loadCustomFoods();
      }

      // 2. Open the nutrition sheet directly so the user can adjust serving and choose meal type
      if (mounted) {
        // Clear custom forms
        _customNameController.clear();
        _customCaloriesController.clear();
        _customProteinController.clear();
        _customCarbsController.clear();
        _customFatController.clear();
        _customFiberController.clear();
        _customServingSizeController.text = '100';

        // Open sheet
        _showNutritionDetailsBottomSheet(newFoodItem, isDark);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save food: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  // --- DYNAMIC NUTRITION SHEET ---
  void _showNutritionDetailsBottomSheet(FoodItem item, bool isDark) {
    final isFav = _favoriteIds.contains(item.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _NutritionDetailSheet(
          item: item,
          isDark: isDark,
          defaultMealType: widget.defaultMealType,
          isFavorite: isFav,
          onFavoriteToggled: (nowFav) => _toggleFavorite(item),
          onLogged: () {
            // Dismiss bottom sheet and go back to home page
            Navigator.pop(context); // Close sheet
            if (mounted) {
              context.pop(); // Close FoodPage, going back to home
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Successfully logged ${item.name}!'),
                  backgroundColor: AppColors.primary,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        );
      },
    );
  }
}

// Inner State-keeping widget for the Bottom Sheet to handle serving slider dynamically
class _NutritionDetailSheet extends StatefulWidget {
  final FoodItem item;
  final bool isDark;
  final String? defaultMealType;
  final bool isFavorite;
  final ValueChanged<bool> onFavoriteToggled;
  final VoidCallback onLogged;

  const _NutritionDetailSheet({
    required this.item,
    required this.isDark,
    this.defaultMealType,
    required this.isFavorite,
    required this.onFavoriteToggled,
    required this.onLogged,
  });

  @override
  State<_NutritionDetailSheet> createState() => _NutritionDetailSheetState();
}

class _NutritionDetailSheetState extends State<_NutritionDetailSheet> {
  late double _quantity;
  late String _selectedMealType;
  late TextEditingController _quantityController;
  late bool _isFavorite;
  bool _isLogging = false;

  // Unit converter states
  late String _selectedUnit;
  late List<String> _availableUnits;
  String? _customUnitName;
  double _customUnitGrams = 100.0;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.servingSize;
    _quantityController = TextEditingController(text: _quantity.toStringAsFixed(0));
    final initialMeal = widget.defaultMealType ?? _inferMealType();
    _selectedMealType = initialMeal == 'Snack' ? 'Snacks' : initialMeal;
    _isFavorite = widget.isFavorite;

    // Available target units selection setup
    _selectedUnit = widget.item.servingUnit;
    _availableUnits = {
      widget.item.servingUnit,
      if (widget.item.servingUnit.toLowerCase() != 'g') 'g',
      'piece',
      'cup',
      'tbsp',
      'Custom Unit...'
    }.toList();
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

  void _toggleFavorite() {
    setState(() {
      _isFavorite = !_isFavorite;
    });
    widget.onFavoriteToggled(_isFavorite);
  }

  // Conversion math logic
  double _getUnitConversionFactor(String targetUnit) {
    final defaultUnit = widget.item.servingUnit.toLowerCase();
    
    if (targetUnit.toLowerCase() == defaultUnit) return 1.0;
    
    if (targetUnit == _customUnitName) {
      final defaultGrams = _getGramsForUnit(defaultUnit);
      return _customUnitGrams / defaultGrams;
    }
    
    final targetGrams = _getGramsForUnit(targetUnit);
    final defaultGrams = _getGramsForUnit(defaultUnit);
    
    return targetGrams / defaultGrams;
  }

  double _getGramsForUnit(String unit) {
    final lower = unit.toLowerCase();
    if (lower == 'g' || lower == 'ml') return 1.0;
    if (lower == 'piece' || lower == 'large' || lower == 'medium' || lower == 'slice' || lower == 'pcs') return 100.0;
    if (lower == 'cup') return 240.0;
    if (lower == 'tbsp') return 15.0;
    return 1.0;
  }

  // Calculate scaled nutrients
  double get _multiplier {
    final conversion = _getUnitConversionFactor(_selectedUnit);
    return (_quantity * conversion) / widget.item.servingSize;
  }

  double get _calories => widget.item.calories * _multiplier;
  double get _protein => widget.item.protein * _multiplier;
  double get _carbs => widget.item.carbs * _multiplier;
  double get _fat => widget.item.fat * _multiplier;
  double get _fiber => widget.item.fiber * _multiplier;
  double get _sugar => widget.item.sugar * _multiplier;
  double get _sodium => widget.item.sodium * _multiplier;
  double get _potassium => widget.item.potassium * _multiplier;
  double get _saturatedFat => widget.item.saturatedFat * _multiplier;

  double get _sliderMax {
    final lower = _selectedUnit.toLowerCase();
    if (lower == 'g' || lower == 'ml') return 1000.0;
    if (lower == 'cup' || lower == 'tbsp' || lower == 'piece' || lower == 'large' || lower == 'medium' || lower == 'slice' || lower == 'pcs' || _selectedUnit == _customUnitName) {
      return 20.0;
    }
    return 100.0;
  }

  void _showCustomUnitDialog() {
    final nameCtrl = TextEditingController();
    final gramsCtrl = TextEditingController(text: '100');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Custom Serving Unit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Unit Label (e.g. Handful, Bowl)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: gramsCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Gram Equivalent (g)',
                  suffixText: 'g',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final grams = double.tryParse(gramsCtrl.text) ?? 100.0;
                if (name.isNotEmpty) {
                  Navigator.pop(context);
                  setState(() {
                    _customUnitName = name;
                    _customUnitGrams = grams;

                    _availableUnits.remove('Custom Unit...');
                    if (!_availableUnits.contains(name)) {
                      _availableUnits.add(name);
                    }
                    _availableUnits.add('Custom Unit...');
                    _selectedUnit = name;
                    _quantity = 1.0;
                    _quantityController.text = '1';
                  });
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  // Clipboard sharing formatter
  Future<void> _shareNutrition() async {
    final sharePayload = '''
Nutrition Facts - ${widget.item.name} ${widget.item.brand.isNotEmpty ? "(${widget.item.brand})" : ""}
Serving size amount: ${_quantity.toStringAsFixed(1)} $_selectedUnit
--------------------------------------------
Calories: ${_calories.toStringAsFixed(0)} kcal
Total Fat: ${_fat.toStringAsFixed(1)}g
Total Carbohydrates: ${_carbs.toStringAsFixed(1)}g
  - Dietary Fiber: ${_fiber.toStringAsFixed(1)}g
  - Total Sugars: ${_sugar.toStringAsFixed(1)}g
Protein: ${_protein.toStringAsFixed(1)}g
Sodium: ${_sodium.toStringAsFixed(0)}mg
Potassium: ${_potassium.toStringAsFixed(0)}mg
--------------------------------------------
Calculated & Shared via NutriAI
''';
    await Clipboard.setData(ClipboardData(text: sharePayload));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Nutrition facts for ${widget.item.name} copied to clipboard!'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildFdaNutritionLabel() {
    const double dvFat = 65;
    const double dvCarbs = 300;
    const double dvFiber = 25;
    const double dvSodium = 2300;
    const double dvPotassium = 3500;
    const double dvSaturatedFat = 20;

    final double fatPct = (_fat / dvFat) * 100;
    final double carbsPct = (_carbs / dvCarbs) * 100;
    final double fiberPct = (_fiber / dvFiber) * 100;
    final double sodiumPct = (_sodium / dvSodium) * 100;
    final double potassiumPct = (_potassium / dvPotassium) * 100;
    final double saturatedFatPct = (_saturatedFat / dvSaturatedFat) * 100;

    final labelColor = widget.isDark ? Colors.white : Colors.black;
    final labelBg = widget.isDark ? AppColors.cardDark : Colors.white;
    final labelBorder = widget.isDark ? Colors.white54 : Colors.black;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: labelBg,
        border: Border.all(color: labelBorder, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nutrition Facts',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: labelColor,
            ),
          ),
          Text(
            'Serving Size ${_quantity.toStringAsFixed(1)} $_selectedUnit',
            style: TextStyle(fontSize: 13, color: labelColor),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            height: 6,
            color: labelBorder,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Amount Per Serving', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: labelColor)),
                  Text(
                    'Calories',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: labelColor),
                  ),
                ],
              ),
              Text(
                _calories.toStringAsFixed(0),
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: labelColor),
              ),
            ],
          ),
          Container(
            height: 4,
            color: labelBorder,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text('% Daily Value*', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: labelColor)),
          ),
          const Divider(height: 4, thickness: 1, color: Colors.grey),
          
          // Total Fat
          _buildFdaLabelRow('Total Fat', '${_fat.toStringAsFixed(1)}g', '${fatPct.toStringAsFixed(0)}%', labelColor, isBold: true),
          const Divider(height: 2, thickness: 0.5, color: Colors.grey),
          _buildFdaLabelRow('  Saturated Fat', '${_saturatedFat.toStringAsFixed(1)}g', '${saturatedFatPct.toStringAsFixed(0)}%', labelColor, indent: 12),
          const Divider(height: 4, thickness: 1, color: Colors.grey),
          
          // Sodium
          _buildFdaLabelRow('Sodium', '${_sodium.toStringAsFixed(0)}mg', '${sodiumPct.toStringAsFixed(0)}%', labelColor, isBold: true),
          const Divider(height: 4, thickness: 1, color: Colors.grey),
          
          // Potassium
          _buildFdaLabelRow('Potassium', '${_potassium.toStringAsFixed(0)}mg', '${potassiumPct.toStringAsFixed(0)}%', labelColor, isBold: true),
          const Divider(height: 4, thickness: 1, color: Colors.grey),
          
          // Total Carbohydrate
          _buildFdaLabelRow('Total Carbohydrate', '${_carbs.toStringAsFixed(1)}g', '${carbsPct.toStringAsFixed(0)}%', labelColor, isBold: true),
          const Divider(height: 2, thickness: 0.5, color: Colors.grey),
          _buildFdaLabelRow('  Dietary Fiber', '${_fiber.toStringAsFixed(1)}g', '${fiberPct.toStringAsFixed(0)}%', labelColor, indent: 12),
          const Divider(height: 2, thickness: 0.5, color: Colors.grey),
          _buildFdaLabelRow('  Total Sugars', '${_sugar.toStringAsFixed(1)}g', '', labelColor, indent: 12),
          const Divider(height: 4, thickness: 1, color: Colors.grey),
          
          // Protein
          _buildFdaLabelRow('Protein', '${_protein.toStringAsFixed(1)}g', '', labelColor, isBold: true),
          Container(
            margin: const EdgeInsets.only(top: 6),
            height: 4,
            color: labelBorder,
          ),
          const SizedBox(height: 4),
          Text(
            '* The % Daily Value (DV) tells you how much a nutrient in a serving of food contributes to a daily diet. 2,000 calories a day is used for general nutrition advice.',
            style: TextStyle(fontSize: 8, fontStyle: FontStyle.italic, color: labelColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFdaLabelRow(String label, String value, String dv, Color color, {bool isBold = false, double indent = 0.0}) {
    return Padding(
      padding: EdgeInsets.only(left: indent, top: 2, bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
              fontSize: 12,
            ),
          ),
          Row(
            children: [
              Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color, fontSize: 12)),
              if (dv.isNotEmpty) ...[
                const SizedBox(width: 24),
                SizedBox(
                  width: 32,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(dv, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 12)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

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

  Widget _buildProductMetadataSection(bool isDark) {
    final item = widget.item;
    final hasGrade = item.nutritionGrade.isNotEmpty;
    final hasNova = item.novaGroup != null;
    final hasEco = item.ecoScore.isNotEmpty;
    final hasIngredients = item.ingredients.isNotEmpty;

    if (!hasGrade && !hasNova && !hasEco && !hasIngredients) {
      return const SizedBox();
    }

    final cardBg = isDark ? AppColors.cardDark : AppColors.cardLight;
    final cardBorder = isDark ? AppColors.borderDark : AppColors.borderLight;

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
                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 20),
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
          if (hasIngredients) ...[
            Text(
              'Ingredients',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: cardBorder, width: 0.5),
              ),
              constraints: const BoxConstraints(maxHeight: 120),
              child: SingleChildScrollView(
                child: Text(
                  item.ingredients,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: isDark ? Colors.white70 : Colors.black87,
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

    // Macro Ratios for visualization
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
      decoration: BoxDecoration(
        color: widget.isDark ? AppColors.backgroundDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: widget.isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Center indicator bar
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: widget.isDark ? Colors.grey[800] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title, Brand, and Action Buttons Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.brand.isNotEmpty ? '${widget.item.name} (${widget.item.brand})' : widget.item.name,
                        style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Category: ${widget.item.category}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.share_rounded),
                      onPressed: _shareNutrition,
                      tooltip: 'Share Nutrition',
                    ),
                    IconButton(
                      icon: Icon(
                        _isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                        color: _isFavorite ? Colors.amber : (widget.isDark ? Colors.grey : Colors.black38),
                      ),
                      onPressed: _toggleFavorite,
                      tooltip: 'Favorite Food',
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),

            // Macro ratio visualization
            Text(
              'Macro Calorie Ratio',
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 16,
                child: totalMacros == 0
                    ? Container(color: widget.isDark ? AppColors.borderDark : Colors.grey[200])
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
            // Open Food Facts Insights
            _buildProductMetadataSection(widget.isDark),
            const SizedBox(height: 20),

            // FDA Nutrition facts label
            _buildFdaNutritionLabel(),
            const Divider(height: 28),

            // Serving size and unit selectors modifier
            Row(
              children: [
                Text(
                  'Adjust Serving Size',
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                
                // Dropdown list for Unit
                DropdownButton<String>(
                  value: _selectedUnit,
                  underline: const SizedBox(),
                  icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                  style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                  items: _availableUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                  onChanged: (val) {
                    if (val == 'Custom Unit...') {
                      _showCustomUnitDialog();
                    } else if (val != null) {
                      setState(() {
                        _selectedUnit = val;
                        // Reset slider scale value to default serving size when swapping units
                        if (val == widget.item.servingUnit) {
                          _quantity = widget.item.servingSize;
                        } else {
                          _quantity = 1.0;
                        }
                        _quantityController.text = _quantity.toStringAsFixed(0);
                      });
                    }
                  },
                ),
                const SizedBox(width: 12),

                // Text field for Quantity
                SizedBox(
                  width: 70,
                  height: 38,
                  child: TextField(
                    controller: _quantityController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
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
              value: _quantity.clamp(1.0, _sliderMax),
              min: 1.0,
              max: _sliderMax,
              divisions: _sliderMax > 50 ? 200 : 40,
              activeColor: AppColors.primary,
              inactiveColor: widget.isDark ? AppColors.borderDark : Colors.grey[200],
              onChanged: (val) {
                setState(() {
                  _quantity = val;
                  _quantityController.text = _quantity.toStringAsFixed(_sliderMax > 50 ? 0 : 1);
                });
              },
            ),
            const Divider(height: 24),

            // Meal Type Chips
            Text(
              'Select Meal Type',
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.bold),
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
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? AppColors.primary : (widget.isDark ? Colors.white : Colors.black87),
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

            // Log Button
            ElevatedButton(
              onPressed: _isLogging ? null : _logItem,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLogging
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'Log to $_selectedMealType',
                      style: AppTextStyles.labelLarge.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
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
