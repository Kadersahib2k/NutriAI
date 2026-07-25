import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

class SetWorkoutGoalsDialog extends StatefulWidget {
  final int initialTargetMinutes;
  final double initialTargetCalories;
  final int initialTargetCount;

  const SetWorkoutGoalsDialog({
    super.key,
    required this.initialTargetMinutes,
    required this.initialTargetCalories,
    required this.initialTargetCount,
  });

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    required int initialTargetMinutes,
    required double initialTargetCalories,
    required int initialTargetCount,
  }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => SetWorkoutGoalsDialog(
        initialTargetMinutes: initialTargetMinutes,
        initialTargetCalories: initialTargetCalories,
        initialTargetCount: initialTargetCount,
      ),
    );
  }

  @override
  State<SetWorkoutGoalsDialog> createState() => _SetWorkoutGoalsDialogState();
}

class _SetWorkoutGoalsDialogState extends State<SetWorkoutGoalsDialog> {
  late int _targetMinutes;
  late double _targetCalories;
  late int _targetCount;

  @override
  void initState() {
    super.initState();
    _targetMinutes = widget.initialTargetMinutes;
    _targetCalories = widget.initialTargetCalories;
    _targetCount = widget.initialTargetCount;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.flag, color: AppColors.primaryGreen, size: 22),
          ),
          const SizedBox(width: 12),
          Text(
            'Daily Workout Goals',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Goal 1: Target Workout Minutes
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Target Duration', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  '$_targetMinutes mins',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.blue),
                ),
              ],
            ),
            Slider(
              value: _targetMinutes.toDouble(),
              min: 15,
              max: 180,
              divisions: 33,
              activeColor: AppColors.blue,
              label: '$_targetMinutes mins',
              onChanged: (val) {
                setState(() {
                  _targetMinutes = val.round();
                });
              },
            ),

            const SizedBox(height: 16),

            // Goal 2: Target Calories Burned
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Target Calorie Burn', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  '${_targetCalories.round()} kcal',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.orange),
                ),
              ],
            ),
            Slider(
              value: _targetCalories,
              min: 100,
              max: 1000,
              divisions: 18,
              activeColor: AppColors.orange,
              label: '${_targetCalories.round()} kcal',
              onChanged: (val) {
                setState(() {
                  _targetCalories = (val / 25).round() * 25.0;
                });
              },
            ),

            const SizedBox(height: 16),

            // Goal 3: Number of Workouts
            const Text('Target Workouts Count', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('1 Session')),
                ButtonSegment(value: 2, label: Text('2 Sessions')),
                ButtonSegment(value: 3, label: Text('3+ Sessions')),
              ],
              selected: {_targetCount},
              onSelectionChanged: (set) {
                setState(() {
                  _targetCount = set.first;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'targetMinutes': _targetMinutes,
              'targetCalories': _targetCalories,
              'targetCount': _targetCount,
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Save Goals', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
