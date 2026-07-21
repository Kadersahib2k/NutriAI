class HealthCalculator {
  HealthCalculator._();

  static int calculateTargetCalories({
    required double weight,
    required double height,
    required int age,
    required String gender,
    required String goal,
    required String activityLevel,
  }) {
    // 1. Calculate BMR (Mifflin-St Jeor)
    double bmr;
    if (gender == 'Male') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    } else if (gender == 'Female') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;
    } else {
      // Other/Default: Average of Male and Female BMR
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 78;
    }

    // 2. Calculate TDEE based on activity level multiplier
    double multiplier;
    switch (activityLevel) {
      case 'Sedentary':
        multiplier = 1.2;
        break;
      case 'Lightly Active':
        multiplier = 1.375;
        break;
      case 'Moderately Active':
        multiplier = 1.55;
        break;
      case 'Very Active':
        multiplier = 1.725;
        break;
      default:
        multiplier = 1.2;
    }
    double tdee = bmr * multiplier;

    // 3. Adjust based on Goal
    double target;
    switch (goal) {
      case 'Lose Weight':
        target = tdee - 500;
        // Apply safe minimum limits (1200 kcal for female, 1500 kcal for male)
        final minLimit = (gender == 'Female') ? 1200.0 : 1500.0;
        if (target < minLimit) target = minLimit;
        break;
      case 'Gain Muscle':
        target = tdee + 300;
        break;
      case 'Maintain Weight':
      default:
        target = tdee;
    }

    return target.round();
  }

  static int calculateTargetWater({
    required double weight,
    required String activityLevel,
  }) {
    // Base: 35 ml per kg of body weight
    double baseWater = weight * 35;

    // Activity adjustment
    double adjustment;
    switch (activityLevel) {
      case 'Sedentary':
        adjustment = 0;
        break;
      case 'Lightly Active':
        adjustment = 250;
        break;
      case 'Moderately Active':
        adjustment = 500;
        break;
      case 'Very Active':
        adjustment = 1000;
        break;
      default:
        adjustment = 0;
    }

    return (baseWater + adjustment).round();
  }
}
