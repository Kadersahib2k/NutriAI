import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../models/exercise_activity.dart';
import '../../../models/exercise_log.dart';
import '../../../controllers/dashboard_controller.dart';
import '../../../utils/exercise_calculator.dart';
import 'add_edit_exercise_dialog.dart';

class ExerciseDetailSheet extends StatefulWidget {
  final ExerciseActivity activity;
  final DateTime selectedDate;

  const ExerciseDetailSheet({
    super.key,
    required this.activity,
    required this.selectedDate,
  });

  static Future<ExerciseLog?> show(
    BuildContext context, {
    required ExerciseActivity activity,
    required DateTime selectedDate,
  }) {
    return showModalBottomSheet<ExerciseLog>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExerciseDetailSheet(
        activity: activity,
        selectedDate: selectedDate,
      ),
    );
  }

  @override
  State<ExerciseDetailSheet> createState() => _ExerciseDetailSheetState();
}

class _ExerciseDetailSheetState extends State<ExerciseDetailSheet> {
  int _durationMinutes = 30;
  String _intensity = 'Moderate';

  final List<String> _intensities = ['Light', 'Moderate', 'Vigorous'];
  final List<int> _suggestedDurations = [15, 30, 45, 60];

  String _getDifficultyLevel(double met) {
    if (met < 4.0) {
      return 'Beginner';
    } else if (met <= 8.0) {
      return 'Intermediate';
    } else {
      return 'Advanced';
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'Beginner':
        return AppColors.primaryGreen;
      case 'Advanced':
        return AppColors.red;
      case 'Intermediate':
      default:
        return AppColors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final act = widget.activity;
    final weight = dashboardController.currentWeight ?? 70.0;

    final double currentMet = act.getMetForIntensity(_intensity);
    final double estimatedCalories = ExerciseCalculator.calculateCaloriesBurned(
      met: currentMet,
      weightKg: weight,
      durationMinutes: _durationMinutes,
    );

    final difficulty = _getDifficultyLevel(currentMet);
    final difficultyColor = _getDifficultyColor(difficulty);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header Banner: Icon, Exercise Name, Category & Difficulty Badge
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                // Exercise Icon Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryGreen.withValues(alpha: 0.2),
                        AppColors.primaryGreen.withValues(alpha: 0.08),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(act.icon, color: AppColors.primaryGreen, size: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Exercise Name
                      Text(
                        act.name,
                        style: AppTextStyles.titleLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Category & Difficulty Badges
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.blue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Category: ${act.category}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.blue),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: difficultyColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.fitness_center, size: 11, color: difficultyColor),
                                const SizedBox(width: 3),
                                Text(
                                  'Level: $difficulty',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: difficultyColor),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Scrollable Content Body
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Description Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: AppColors.primaryGreen, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            act.description,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // MET Intensity Matrix Rates
                  Text(
                    'Intensity & MET Rates',
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      _buildMetCard('Light', act.metLight, weight, isDark),
                      const SizedBox(width: 8),
                      _buildMetCard('Moderate', act.metModerate, weight, isDark),
                      const SizedBox(width: 8),
                      _buildMetCard('Vigorous', act.metVigorous, weight, isDark),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Control 1: Adjust Intensity
                  Text(
                    'Adjust Intensity Level',
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 10),

                  SegmentedButton<String>(
                    segments: _intensities.map((level) {
                      return ButtonSegment<String>(
                        value: level,
                        label: Text(level),
                        icon: Icon(
                          level == 'Light'
                              ? Icons.nature
                              : (level == 'Vigorous' ? Icons.bolt : Icons.directions_run),
                          size: 16,
                        ),
                      );
                    }).toList(),
                    selected: {_intensity},
                    onSelectionChanged: (set) {
                      setState(() {
                        _intensity = set.first;
                      });
                    },
                  ),

                  const SizedBox(height: 24),

                  // Control 2: Select Duration
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Suggested Duration',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      Text(
                        ExerciseCalculator.formatDuration(_durationMinutes),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Suggested Duration Preset Chips
                  Row(
                    children: _suggestedDurations.map((mins) {
                      final isSelected = _durationMinutes == mins;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('${mins}m'),
                          selected: isSelected,
                          selectedColor: AppColors.primaryGreen,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _durationMinutes = mins;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),

                  // Duration Slider
                  Slider(
                    value: _durationMinutes.toDouble(),
                    min: 5,
                    max: 120,
                    divisions: 23,
                    activeColor: AppColors.primaryGreen,
                    label: '$_durationMinutes mins',
                    onChanged: (val) {
                      setState(() {
                        _durationMinutes = val.round();
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // Estimated Calories Burned Box
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF334155), const Color(0xFF1E293B)]
                            : [AppColors.orange.withValues(alpha: 0.12), AppColors.orange.withValues(alpha: 0.05)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.orange.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ESTIMATED CALORIES BURNED',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'MET $currentMet • Intensity: $_intensity',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${estimatedCalories.round()}',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: AppColors.orange,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'kcal',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Control 3: Save Workout Action Button
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final navigator = Navigator.of(context);
                            final log = await AddEditExerciseDialog.show(
                              context,
                              preselectedActivity: act,
                              initialDate: widget.selectedDate,
                            );
                            if (log != null) {
                              navigator.pop(log);
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.edit_note),
                          label: const Text('Customize'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final start = widget.selectedDate;
                            final end = start.add(Duration(minutes: _durationMinutes));
                            final log = ExerciseLog(
                              id: '',
                              activityName: act.name,
                              durationMinutes: _durationMinutes,
                              caloriesBurned: estimatedCalories,
                              timestamp: widget.selectedDate,
                              category: act.category,
                              intensity: _intensity,
                              met: currentMet,
                              startTime: start,
                              endTime: end,
                            );
                            Navigator.pop(context, log);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 2,
                          ),
                          icon: const Icon(Icons.save),
                          label: const Text('Save Workout', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetCard(String label, double met, double weightKg, bool isDark) {
    final double burn30m = ExerciseCalculator.calculateCaloriesBurned(
      met: met,
      weightKg: weightKg,
      durationMinutes: 30,
    );

    final isSelected = _intensity.toLowerCase() == label.toLowerCase();

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _intensity = label;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryGreen.withValues(alpha: 0.15)
                : (isDark ? AppColors.backgroundDark : AppColors.backgroundLight),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryGreen
                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? AppColors.primaryGreen
                      : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'MET $met',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.blue),
              ),
              const SizedBox(height: 2),
              Text(
                '~${burn30m.round()} kcal/30m',
                style: TextStyle(
                  fontSize: 10,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
