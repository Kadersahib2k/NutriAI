import '../models/food_item.dart';

class FoodCatalog {
  FoodCatalog._();

  static final List<FoodItem> defaultFoods = presetFoods.map((food) => enrichFoodItem(food)).toList();

  /// A small, high-quality list of preset/popular foods to serve as recommendations,
  /// fallbacks, and default views when the search query is empty.
  static final List<FoodItem> presetFoods = [
    FoodItem(
      id: 'chicken_breast',
      name: 'Chicken Breast (Cooked)',
      brand: 'Tyson',
      calories: 165,
      protein: 31.0,
      carbs: 0.0,
      fat: 3.6,
      fiber: 0.0,
      sugar: 0.0,
      sodium: 74.0,
      potassium: 256.0,
      imageUrl: 'https://images.unsplash.com/photo-1604503468506-a8da13d82791?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Protein',
    ),
    FoodItem(
      id: 'salmon',
      name: 'Salmon Fillet (Cooked)',
      brand: 'Fresh Catch',
      calories: 206,
      protein: 22.0,
      carbs: 0.0,
      fat: 13.0,
      fiber: 0.0,
      sugar: 0.0,
      sodium: 61.0,
      potassium: 363.0,
      imageUrl: 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Protein',
    ),
    FoodItem(
      id: 'egg_whole',
      name: 'Whole Egg (Boiled)',
      brand: "Eggland's Best",
      calories: 78,
      protein: 6.3,
      carbs: 0.6,
      fat: 5.3,
      fiber: 0.0,
      sugar: 0.6,
      sodium: 62.0,
      potassium: 63.0,
      imageUrl: 'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=500&auto=format&fit=crop&q=60',
      servingSize: 1.0,
      servingUnit: 'large',
      category: 'Protein',
    ),
    FoodItem(
      id: 'egg_white',
      name: 'Egg White (Boiled)',
      brand: 'Egg Beaters',
      calories: 17,
      protein: 3.6,
      carbs: 0.2,
      fat: 0.1,
      fiber: 0.0,
      sugar: 0.2,
      sodium: 55.0,
      potassium: 54.0,
      imageUrl: 'https://images.unsplash.com/photo-1516448620398-c5f44bf9f441?w=500&auto=format&fit=crop&q=60',
      servingSize: 1.0,
      servingUnit: 'large',
      category: 'Protein',
    ),
    FoodItem(
      id: 'tofu_firm',
      name: 'Tofu (Firm)',
      brand: 'House Foods',
      calories: 144,
      protein: 17.0,
      carbs: 3.0,
      fat: 8.5,
      fiber: 2.0,
      sugar: 1.0,
      sodium: 12.0,
      potassium: 242.0,
      imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Protein',
    ),
    FoodItem(
      id: 'greek_yogurt_plain',
      name: 'Greek Yogurt (Plain)',
      brand: 'Chobani',
      calories: 59,
      protein: 10.0,
      carbs: 3.6,
      fat: 0.4,
      fiber: 0.0,
      sugar: 3.2,
      sodium: 36.0,
      potassium: 141.0,
      imageUrl: 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Dairy',
    ),
    FoodItem(
      id: 'sweet_potato_baked',
      name: 'Sweet Potato (Baked)',
      brand: 'USDA Organic',
      calories: 90,
      protein: 2.0,
      carbs: 21.0,
      fat: 0.2,
      fiber: 3.3,
      sugar: 6.0,
      sodium: 36.0,
      potassium: 475.0,
      imageUrl: 'https://images.unsplash.com/photo-1596097635121-14b63b7a0c19?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Vegetable',
    ),
    FoodItem(
      id: 'apple',
      name: 'Apple (With Skin)',
      brand: 'USDA Organic',
      calories: 52,
      protein: 0.3,
      carbs: 14.0,
      fat: 0.2,
      fiber: 2.4,
      sugar: 10.0,
      sodium: 1.0,
      potassium: 107.0,
      imageUrl: 'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Fruit',
    ),
    FoodItem(
      id: 'banana',
      name: 'Banana (Raw)',
      brand: 'Chiquita',
      calories: 89,
      protein: 1.1,
      carbs: 23.0,
      fat: 0.3,
      fiber: 2.6,
      sugar: 12.0,
      sodium: 1.0,
      potassium: 358.0,
      imageUrl: 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Fruit',
    ),
    FoodItem(
      id: 'cucumber',
      name: 'Cucumber (With Skin)',
      brand: 'USDA Organic',
      calories: 15,
      protein: 0.7,
      carbs: 3.6,
      fat: 0.1,
      fiber: 0.5,
      sugar: 1.7,
      sodium: 2.0,
      potassium: 147.0,
      imageUrl: 'https://images.unsplash.com/photo-1628184926374-1a861f224483?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Vegetable',
    ),
    FoodItem(
      id: 'blueberries',
      name: 'Blueberries (Raw)',
      brand: "Driscoll's",
      calories: 57,
      protein: 0.7,
      carbs: 14.0,
      fat: 0.3,
      fiber: 2.4,
      sugar: 10.0,
      sodium: 1.0,
      potassium: 77.0,
      imageUrl: 'https://images.unsplash.com/photo-1601004890684-d8cbf643f5f2?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Fruit',
    ),
    FoodItem(
      id: 'almonds',
      name: 'Almonds (Whole Raw)',
      brand: 'Blue Diamond',
      calories: 579,
      protein: 21.0,
      carbs: 22.0,
      fat: 50.0,
      fiber: 12.0,
      sugar: 4.4,
      sodium: 1.0,
      potassium: 733.0,
      imageUrl: 'https://images.unsplash.com/photo-1508061253366-f7da158b6d46?w=500&auto=format&fit=crop&q=60',
      servingSize: 100.0,
      servingUnit: 'g',
      category: 'Snack',
    ),
  ];

  static List<FoodItem> search(String query, {String? category}) {
    final cleanQuery = query.trim().toLowerCase();
    
    return defaultFoods.where((food) {
      final matchesQuery = cleanQuery.isEmpty || 
          food.name.toLowerCase().contains(cleanQuery) || 
          food.brand.toLowerCase().contains(cleanQuery);
      final matchesCategory = category == null || category == 'All' || food.category == category;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  /// Categorize food dynamically based on keywords if the API doesn't specify a standard category
  static String classifyCategory(String name, String originalCategory) {
    final orig = originalCategory.trim().toLowerCase();
    if (orig.isNotEmpty && orig != 'other') {
      if (orig == 'fruits') return 'Fruit';
      if (orig == 'vegetables') return 'Vegetable';
      if (orig == 'drinks' || orig == 'beverages') return 'Beverage';
      if (orig == 'snacks') return 'Snack';
      if (orig == 'grains') return 'Grain';
      
      return originalCategory[0].toUpperCase() + originalCategory.substring(1).toLowerCase();
    }

    final lower = name.toLowerCase();
    
    if (lower.contains('milk') || lower.contains('yogurt') || lower.contains('cheese') ||
        lower.contains('curd') || lower.contains('butter') || lower.contains('raita') ||
        lower.contains('lassi') || lower.contains('paneer') || lower.contains('whey') ||
        lower.contains('cream') || lower.contains('kefir') || lower.contains('mozzarella')) {
      return 'Dairy';
    }

    if (lower.contains('chicken') || lower.contains('salmon') || lower.contains('tuna') ||
        lower.contains('beef') || lower.contains('pork') || lower.contains('turkey') ||
        lower.contains('shrimp') || lower.contains('fish') || lower.contains('egg') ||
        lower.contains('tofu') || lower.contains('meat') || lower.contains('steak') ||
        lower.contains('halibut') || lower.contains('protein powder') || lower.contains('whey protein') ||
        lower.contains('tempeh') || lower.contains('mutton') || lower.contains('seafood')) {
      return 'Protein';
    }

    if (lower.contains('apple') || lower.contains('banana') || lower.contains('berry') ||
        lower.contains('strawberries') || lower.contains('blueberries') || lower.contains('grapes') ||
        lower.contains('orange') || lower.contains('melon') || lower.contains('watermelon') ||
        lower.contains('mango') || lower.contains('peach') || lower.contains('pear') ||
        lower.contains('pineapple') || lower.contains('kiwi') || lower.contains('plum') ||
        lower.contains('lemon') || lower.contains('lime') || lower.contains('papaya') ||
        lower.contains('avocado') || lower.contains('cherry') || lower.contains('apricot') ||
        lower.contains('grapefruit') || lower.contains('fig') || lower.contains('fruit')) {
      return 'Fruit';
    }

    if (lower.contains('spinach') || lower.contains('broccoli') || lower.contains('carrot') ||
        lower.contains('tomato') || lower.contains('cucumber') || lower.contains('cabbage') ||
        lower.contains('lettuce') || lower.contains('potato') || lower.contains('onion') ||
        lower.contains('garlic') || lower.contains('cauliflower') || lower.contains('pepper') ||
        lower.contains('kale') || lower.contains('asparagus') || lower.contains('celery') ||
        lower.contains('peas') || lower.contains('squash') || lower.contains('mushroom') ||
        lower.contains('eggplant') || lower.contains('zucchini') || lower.contains('radish') ||
        lower.contains('salad') || lower.contains('vegetable') || lower.contains('greens') ||
        lower.contains('sprouts')) {
      return 'Vegetable';
    }

    if (lower.contains('rice') || lower.contains('oats') || lower.contains('wheat') ||
        lower.contains('quinoa') || lower.contains('bread') || lower.contains('cereal') ||
        lower.contains('flour') || lower.contains('pasta') || lower.contains('noodle') ||
        lower.contains('grain') || lower.contains('barley') || lower.contains('tortilla') ||
        lower.contains('millet') || lower.contains('roti') || lower.contains('chapati') ||
        lower.contains('bagel') || lower.contains('granola')) {
      return 'Grain';
    }

    if (lower.contains('pizza') || lower.contains('burger') || lower.contains('fries') ||
        lower.contains('taco') || lower.contains('burrito') || lower.contains('hot dog') ||
        lower.contains('sandwich') || lower.contains('subway') || lower.contains('mcdonald') ||
        lower.contains('burger king') || lower.contains('starbucks') || lower.contains('kfc')) {
      return 'Fast Food';
    }

    if (lower.contains('juice') || lower.contains('soda') || lower.contains('tea') ||
        lower.contains('coffee') || lower.contains('water') || lower.contains('beverage') ||
        lower.contains('drink') || lower.contains('smoothie') || lower.contains('cola') ||
        lower.contains('coke') || lower.contains('sprite') || lower.contains('pepsi') ||
        lower.contains('shake') || lower.contains('energy drink') || lower.contains('fanta') ||
        lower.contains('beer') || lower.contains('wine')) {
      return 'Beverage';
    }

    if (lower.contains('snack') || lower.contains('cookie') || lower.contains('chip') ||
        lower.contains('nut') || lower.contains('almond') || lower.contains('cashew') ||
        lower.contains('peanut') || lower.contains('walnut') || lower.contains('pistachio') ||
        lower.contains('popcorn') || lower.contains('cracker') || lower.contains('chocolate') ||
        lower.contains('candy') || lower.contains('munchies') || lower.contains('bar') ||
        lower.contains('trail mix') || lower.contains('pretzel') || lower.contains('raisin') ||
        lower.contains('dates') || lower.contains('seeds')) {
      return 'Snack';
    }

    return 'Other';
  }

  /// Get placeholder food images from Unsplash based on the category
  static String getCategoryPlaceholderImage(String category) {
    switch (category.toLowerCase()) {
      case 'protein':
        return 'https://images.unsplash.com/photo-1544025162-d76694265947?w=500&auto=format&fit=crop&q=60';
      case 'fruit':
        return 'https://images.unsplash.com/photo-1619566636858-adf3ef46400b?w=500&auto=format&fit=crop&q=60';
      case 'vegetable':
        return 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=500&auto=format&fit=crop&q=60';
      case 'grain':
        return 'https://images.unsplash.com/photo-1574316071802-0d684efa7bf5?w=500&auto=format&fit=crop&q=60';
      case 'dairy':
        return 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=500&auto=format&fit=crop&q=60';
      case 'snack':
        return 'https://images.unsplash.com/photo-1590080875515-8a3a8dc5735e?w=500&auto=format&fit=crop&q=60';
      case 'beverage':
        return 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?w=500&auto=format&fit=crop&q=60';
      case 'fast food':
        return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=500&auto=format&fit=crop&q=60';
      default:
        return 'https://images.unsplash.com/photo-1498837167922-ddd27525d352?w=500&auto=format&fit=crop&q=60';
    }
  }

  /// Get specific food image if a keyword matches, otherwise returns category placeholder
  static String getFoodSpecificImage(String name, String category) {
    final lower = name.toLowerCase();

    if (lower.contains('sweet potato') || lower.contains('yam')) {
      return 'https://images.unsplash.com/photo-1596097635121-14b63b7a0c19?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('chicken') || lower.contains('poultry')) {
      return 'https://images.unsplash.com/photo-1604503468506-a8da13d82791?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('salmon')) {
      return 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('egg')) {
      return 'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('tofu')) {
      return 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('yogurt') || lower.contains('curd')) {
      return 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('apple')) {
      return 'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('banana')) {
      return 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('cucumber')) {
      return 'https://images.unsplash.com/photo-1628184926374-1a861f224483?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('blueberries') || lower.contains('blueberry')) {
      return 'https://images.unsplash.com/photo-1601004890684-d8cbf643f5f2?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('almond') || lower.contains('almonds')) {
      return 'https://images.unsplash.com/photo-1508061253366-f7da158b6d46?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('spinach')) {
      return 'https://images.unsplash.com/photo-1576045057995-568f588f82fb?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('broccoli')) {
      return 'https://images.unsplash.com/photo-1452967712862-0cca1839ff27?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('milk')) {
      return 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('cheese')) {
      return 'https://images.unsplash.com/photo-1486887396153-fa416525c108?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('rice')) {
      return 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('oats') || lower.contains('oatmeal')) {
      return 'https://images.unsplash.com/photo-1586444248902-2f64eddc13df?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('bread') || lower.contains('roti') || lower.contains('chapati') || lower.contains('tortilla') || lower.contains('flatbread')) {
      return 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('pasta') || lower.contains('noodle') || lower.contains('spaghetti') || lower.contains('macaroni')) {
      return 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('avocado')) {
      return 'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('strawberry') || lower.contains('strawberries')) {
      return 'https://images.unsplash.com/photo-1464965911861-746a04b4bca6?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('orange') || lower.contains('citrus') || lower.contains('tangerine')) {
      return 'https://images.unsplash.com/photo-1611080626919-7cf5a9dbab5b?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('grape') || lower.contains('grapes')) {
      return 'https://images.unsplash.com/photo-1537640538966-79f369143f8f?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('carrot') || lower.contains('carrots')) {
      return 'https://images.unsplash.com/photo-1598170845058-32b9d6a5da37?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('tomato') || lower.contains('tomatoes')) {
      return 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('salad') || lower.contains('lettuce') || lower.contains('greens')) {
      return 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('steak') || lower.contains('beef') || lower.contains('pork') || lower.contains('mutton') || lower.contains('meat')) {
      return 'https://images.unsplash.com/photo-1544025162-d76694265947?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('fish') || lower.contains('tuna') || lower.contains('seafood') || lower.contains('shrimp') || lower.contains('crab')) {
      return 'https://images.unsplash.com/photo-1534604973900-c43ab4c2e0ab?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('pizza')) {
      return 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('burger') || lower.contains('hamburger')) {
      return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('fries') || lower.contains('french fries') || lower.contains('chips')) {
      return 'https://images.unsplash.com/photo-1576107232684-1279f390859f?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('coffee') || lower.contains('espresso') || lower.contains('latte') || lower.contains('cappuccino')) {
      return 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('tea') || lower.contains('chai')) {
      return 'https://images.unsplash.com/photo-1576092768241-dec231879fc3?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('juice') || lower.contains('smoothie')) {
      return 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('water') || lower.contains('seltzer') || lower.contains('soda') || lower.contains('cola')) {
      return 'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('cookie') || lower.contains('biscuit') || lower.contains('cake') || lower.contains('pastry')) {
      return 'https://images.unsplash.com/photo-1499636136210-6f4ee912704e?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('chocolate') || lower.contains('cocoa') || lower.contains('fudge')) {
      return 'https://images.unsplash.com/photo-1481391319762-47dff72954d4?w=500&auto=format&fit=crop&q=60';
    }
    if (lower.contains('nut') || lower.contains('nuts') || lower.contains('peanut') || lower.contains('cashew') || lower.contains('walnut') || lower.contains('pistachio')) {
      return 'https://images.unsplash.com/photo-1590080875515-8a3a8dc5735e?w=500&auto=format&fit=crop&q=60';
    }

    // Default fallback to category image
    return getCategoryPlaceholderImage(category);
  }

  /// Enrich a food item with cuisine mapping, diet type mapping, health tags, allergens, and meal recommendations
  static FoodItem enrichFoodItem(FoodItem food) {
    final nameLower = food.name.toLowerCase();
    final idLower = food.id.toLowerCase();
    
    // Classify category dynamically first
    final category = classifyCategory(food.name, food.category);
    final categoryLower = category.toLowerCase();

    // 1. Cuisine mapping
    String cuisine = 'Western'; // Default
    final southIndianKeywords = [
      'dosa', 'idli', 'adai', ' pesarattu', 'upma', 'uttapam', 'appam', 'idiyappam', 
      'poriyal', 'sambharam', 'chaas', 'buttermilk'
    ];
    final northIndianKeywords = [
      'paneer', 'bhurji', 'roti', 'phulka', 'chapati', 'dal tadka', 'dal fry', 
      'rajma', 'chole', 'aloo gobi', 'bhindi masala', 'makhana', 'sundal', 'lassi', 
      'chaat', 'khichdi', 'pulao', 'curry', 'biryani', 'masala', 'bhel', 'murmura', 
      'rice based', 'lentils', 'vegetable curries', 'roti options', 'side dishes'
    ];
    if (southIndianKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      cuisine = 'South Indian';
    } else if (northIndianKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      cuisine = 'North Indian';
    } else if (nameLower.contains('greek') || nameLower.contains('togo') || nameLower.contains('mcd') || nameLower.contains('pizza') || nameLower.contains('burger')) {
      cuisine = 'Western';
    } else if (categoryLower == 'fruit' || categoryLower == 'vegetable') {
      cuisine = 'General';
    }

    // 2. Diet Type mapping
    String dietType = 'Vegetarian';
    final nonVegKeywords = ['chicken', 'salmon', 'tuna', 'fish', 'meat', 'beef', 'pork', 'turkey', 'shrimp', 'crab'];
    final eggKeywords = ['egg', 'omelette', 'bhurji'];
    final dairyKeywords = ['milk', 'cheese', 'paneer', 'curd', 'yogurt', 'butter', 'lassi', 'raita', 'whey'];
    
    if (nonVegKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      dietType = 'Non-Vegetarian';
    } else if (eggKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      dietType = 'Non-Vegetarian';
    } else {
      final isDairyOrEgg = dairyKeywords.any((k) => nameLower.contains(k) || idLower.contains(k));
      if (!isDairyOrEgg) {
        dietType = 'Vegan';
      } else {
        dietType = 'Vegetarian';
      }
    }

    // 3. Health Tags mapping
    final List<String> healthTags = [];
    
    // Weight Loss
    final weightLossKeywords = [
      'oats', 'ragi', 'brown_rice', 'brown rice', 'quinoa', 'millet', 'chicken', 
      'fish', 'salmon', 'tuna', 'sprout', 'salad', 'soup', 'greek', 'yogurt'
    ];
    if (weightLossKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      healthTags.add('Weight Loss');
    }

    // Muscle Gain
    final muscleGainKeywords = [
      'egg', 'omelette', 'bhurji', 'chicken', 'fish', 'salmon', 'tuna', 'paneer', 
      'tofu', 'soya', 'dal', 'lentil', 'rajma', 'chole', 'chickpea', 'peanut', 'greek', 'yogurt'
    ];
    if (muscleGainKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      healthTags.add('Muscle Gain');
    }

    // Diabetes Friendly
    final diabetesKeywords = [
      'millet', 'brown_rice', 'brown rice', 'ragi', 'oats', 'sprout', 'spinach', 
      'palak', 'broccoli', 'cabbage', 'bitter gourd', 'karela', 'chickpea', 'chana', 'moong'
    ];
    if (diabetesKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      healthTags.add('Diabetes Friendly');
    }

    // Heart Healthy
    final heartHealthyKeywords = [
      'oats', 'olive', 'fish', 'salmon', 'tuna', 'almond', 'walnut', 'flax', 
      'spinach', 'palak', 'cabbage', 'broccoli', 'millet'
    ];
    if (heartHealthyKeywords.any((k) => nameLower.contains(k) || idLower.contains(k)) || categoryLower == 'fruit') {
      healthTags.add('Heart Healthy');
    }

    // High Protein
    final highProteinKeywords = [
      'egg', 'omelette', 'bhurji', 'chicken', 'fish', 'salmon', 'tuna', 'paneer', 
      'tofu', 'soya', 'dal', 'lentil', 'chickpea', 'chana', 'greek', 'yogurt', 'protein'
    ];
    if (highProteinKeywords.any((k) => nameLower.contains(k) || idLower.contains(k)) || food.protein >= 8.0) {
      healthTags.add('High Protein');
    }

    // High Fiber
    final highFiberKeywords = [
      'oats', 'millet', 'bean', 'wheat', 'roti', 'chapati', 'phulka', 'flax', 'chia', 'fiber'
    ];
    if (highFiberKeywords.any((k) => nameLower.contains(k) || idLower.contains(k)) || categoryLower == 'fruit' || categoryLower == 'vegetable' || food.fiber >= 3.0) {
      healthTags.add('High Fiber');
    }

    // 4. Allergens mapping
    final List<String> allergens = [];
    if (nameLower.contains('milk') || nameLower.contains('paneer') || nameLower.contains('curd') || 
        nameLower.contains('yogurt') || nameLower.contains('cheese') || nameLower.contains('lassi') || 
        nameLower.contains('buttermilk') || nameLower.contains('raita') || nameLower.contains('whey')) {
      allergens.add('Milk');
    }
    if (nameLower.contains('wheat') || nameLower.contains('roti') || nameLower.contains('phulka') || 
        nameLower.contains('chapati') || nameLower.contains('upma') || nameLower.contains('pasta') || nameLower.contains('bread')) {
      allergens.add('Gluten');
    }
    if (nameLower.contains('peanut') || nameLower.contains('almond') || nameLower.contains('walnut') || 
        nameLower.contains('cashew') || nameLower.contains('pistachio')) {
      allergens.add('Nuts');
    }
    if (nameLower.contains('soy') || nameLower.contains('tofu')) {
      allergens.add('Soy');
    }
    if (nameLower.contains('egg') || nameLower.contains('omelette') || nameLower.contains('bhurji')) {
      allergens.add('Eggs');
    }

    // 5. Meal Types mapping
    final List<String> mealTypes = [];
    final breakfastKeywords = [
      'idli', 'dosa', 'omelette', 'scramble', 'upma', 'uttapam', 'appam', 'oats', 'porridge', 'muesli', 'granola'
    ];
    final snackKeywords = [
      'snack', 'almond', 'peanut', 'walnut', 'cashew', 'pistachio', 'raisin', 'dates', 'figs', 'chia', 'flax', 
      'seed', 'makhana', 'bhel', 'murmura', 'chaat', 'salad', 'sticks', 'cookie'
    ];
    final drinkKeywords = [
      'smoothie', 'juice', 'water', 'tea', 'drink', 'lassi', 'chaas', 'buttermilk'
    ];
    
    if (breakfastKeywords.any((k) => nameLower.contains(k) || idLower.contains(k))) {
      mealTypes.add('Breakfast');
    }
    if (snackKeywords.any((k) => nameLower.contains(k) || idLower.contains(k)) || categoryLower == 'fruit') {
      mealTypes.add('Snack');
    }
    if (drinkKeywords.any((k) => nameLower.contains(k) || idLower.contains(k)) || categoryLower == 'beverage') {
      mealTypes.add('Snack'); // Drinks are suitable as snack-time beverages
    }
    if (nameLower.contains('rice') || nameLower.contains('pulao') || nameLower.contains('khichdi') || 
        nameLower.contains('roti') || nameLower.contains('chapati') || nameLower.contains('phulka') || 
        nameLower.contains('dal') || nameLower.contains('curry') || nameLower.contains('masala') || 
        nameLower.contains('chicken') || nameLower.contains('fish') || nameLower.contains('subji') || 
        nameLower.contains('soup') || nameLower.contains('salad') || nameLower.contains('bowl') || 
        categoryLower == 'protein') {
      mealTypes.add('Lunch');
      mealTypes.add('Dinner');
    }
    
    if (mealTypes.isEmpty) {
      mealTypes.add('Lunch');
      mealTypes.add('Dinner');
    }

    // 6. Meal Time Recommendation
    String mealTimeRecommendation = 'Anytime';
    if (mealTypes.contains('Breakfast') && !mealTypes.contains('Lunch')) {
      mealTimeRecommendation = 'Morning';
    } else if (mealTypes.contains('Lunch') && !mealTypes.contains('Dinner')) {
      mealTimeRecommendation = 'Afternoon';
    } else if (mealTypes.contains('Dinner') && !mealTypes.contains('Breakfast')) {
      mealTimeRecommendation = 'Night';
    } else if (mealTypes.contains('Breakfast') && mealTypes.contains('Dinner')) {
      mealTimeRecommendation = 'Morning/Night';
    }

    return food.copyWith(
      category: category,
      cuisine: cuisine,
      dietType: dietType,
      mealTypes: mealTypes,
      healthTags: healthTags,
      allergens: allergens,
      mealTimeRecommendation: mealTimeRecommendation,
      imageUrl: food.imageUrl.isEmpty ? getFoodSpecificImage(food.name, category) : food.imageUrl,
    );
  }
}
