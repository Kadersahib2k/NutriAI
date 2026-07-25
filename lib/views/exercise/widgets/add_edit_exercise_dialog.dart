import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../models/exercise_log.dart';
import '../../../models/exercise_activity.dart';
import '../../../controllers/dashboard_controller.dart';
import '../../../utils/exercise_calculator.dart';

class AddEditExerciseDialog extends StatefulWidget {
  final ExerciseLog? existingLog;
  final DateTime initialDate;
  final ExerciseActivity? preselectedActivity;

  const AddEditExerciseDialog({
    super.key,
    this.existingLog,
    required this.initialDate,
    this.preselectedActivity,
  });

  static Future<ExerciseLog?> show(
    BuildContext context, {
    ExerciseLog? existingLog,
    required DateTime initialDate,
    ExerciseActivity? preselectedActivity,
  }) {
    return showModalBottomSheet<ExerciseLog>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddEditExerciseDialog(
        existingLog: existingLog,
        initialDate: initialDate,
        preselectedActivity: preselectedActivity,
      ),
    );
  }

  @override
  State<AddEditExerciseDialog> createState() => _AddEditExerciseDialogState();
}

class _AddEditExerciseDialogState extends State<AddEditExerciseDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _durationController;
  late TextEditingController _caloriesController;
  late TextEditingController _notesController;

  ExerciseActivity? _selectedPreset;
  String _selectedCategory = 'Cardio';
  String _selectedIntensity = 'Moderate';
  bool _isManualCalorieOverride = false;
  late DateTime _timestamp;

  final List<String> _categories = ['Cardio', 'Strength', 'Flexibility', 'Sports', 'Other'];
  final List<String> _intensities = ['Light', 'Moderate', 'Vigorous'];

  @override
  void initState() {
    super.initState();
    final log = widget.existingLog;
    _timestamp = log?.timestamp ?? widget.initialDate;

    if (log != null) {
      _nameController = TextEditingController(text: log.activityName);
      _durationController = TextEditingController(text: log.durationMinutes.toString());
      _caloriesController = TextEditingController(text: log.caloriesBurned.toStringAsFixed(1));
      _notesController = TextEditingController(text: log.notes ?? '');
      _selectedCategory = log.category;
      _selectedIntensity = log.intensity;
      _isManualCalorieOverride = true;

      // Match preset if possible
      try {
        _selectedPreset = defaultExerciseActivities.firstWhere(
          (a) => a.name.toLowerCase() == log.activityName.toLowerCase(),
        );
      } catch (_) {}
    } else if (widget.preselectedActivity != null) {
      _selectedPreset = widget.preselectedActivity;
      _selectedCategory = widget.preselectedActivity!.category;
      _nameController = TextEditingController(text: widget.preselectedActivity!.name);
      _durationController = TextEditingController(text: '30');
      _caloriesController = TextEditingController();
      _notesController = TextEditingController();
      _recalculateCalories();
    } else {
      _selectedPreset = defaultExerciseActivities.first; // Default Running
      _nameController = TextEditingController(text: _selectedPreset!.name);
      _selectedCategory = _selectedPreset!.category;
      _durationController = TextEditingController(text: '30');
      _caloriesController = TextEditingController();
      _notesController = TextEditingController();
      _recalculateCalories();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _caloriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _recalculateCalories() {
    if (_isManualCalorieOverride) return;

    final duration = int.tryParse(_durationController.text) ?? 0;
    if (duration <= 0) {
      _caloriesController.text = '0.0';
      return;
    }

    double met = 4.0;
    if (_selectedPreset != null) {
      met = _selectedPreset!.getMetForIntensity(_selectedIntensity);
    } else {
      // Default METs by intensity if custom
      switch (_selectedIntensity) {
        case 'Light':
          met = 3.0;
          break;
        case 'Vigorous':
          met = 7.5;
          break;
        case 'Moderate':
        default:
          met = 5.0;
      }
    }

    final weight = dashboardController.currentWeight ?? 70.0;
    final burned = ExerciseCalculator.calculateCaloriesBurned(
      met: met,
      weightKg: weight,
      durationMinutes: duration,
    );

    setState(() {
      _caloriesController.text = burned.toStringAsFixed(1);
    });
  }

  void _selectPreset(ExerciseActivity activity) {
    setState(() {
      _selectedPreset = activity;
      _nameController.text = activity.name;
      _selectedCategory = activity.category;
      _isManualCalorieOverride = false;
      _recalculateCalories();
    });
  }

  void _addMinutes(int addedMins) {
    final current = int.tryParse(_durationController.text) ?? 0;
    final next = (current + addedMins).clamp(5, 300);
    _durationController.text = next.toString();
    _recalculateCalories();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEditing = widget.existingLog != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Bottom sheet handle bar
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

            // Dialog Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: AppColors.primaryGreen,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEditing ? 'Edit Workout Log' : 'Log Workout',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                        ),
                        Text(
                          'Track calories burned & active minutes',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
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

            // Scrollable Form Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Preset Activity Selector Chips
                      Text(
                        'Activity Preset Catalog',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: defaultExerciseActivities.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final act = defaultExerciseActivities[index];
                            final isSelected = _selectedPreset?.id == act.id;
                            return ChoiceChip(
                              avatar: Icon(
                                act.icon,
                                size: 16,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? AppColors.primaryGreen : AppColors.primaryGreen),
                              ),
                              label: Text(act.name),
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.primaryGreen,
                              backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                              onSelected: (_) => _selectPreset(act),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Activity Name Input
                      TextFormField(
                        controller: _nameController,
                        style: TextStyle(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Activity Name *',
                          prefixIcon: Icon(
                            _selectedPreset?.icon ?? Icons.directions_run,
                            color: AppColors.primaryGreen,
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onChanged: (_) {
                          if (_selectedPreset != null &&
                              _nameController.text.trim() != _selectedPreset!.name) {
                            setState(() => _selectedPreset = null);
                          }
                        },
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter activity name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Category & Intensity Selection Row
                      Row(
                        children: [
                          // Category Dropdown
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedCategory,
                              decoration: InputDecoration(
                                labelText: 'Category',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              ),
                              items: _categories.map((cat) {
                                return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 14)));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedCategory = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Intensity Dropdown
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedIntensity,
                              decoration: InputDecoration(
                                labelText: 'Intensity',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              ),
                              items: _intensities.map((intense) {
                                return DropdownMenuItem(value: intense, child: Text(intense, style: const TextStyle(fontSize: 14)));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedIntensity = val;
                                    _recalculateCalories();
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Duration Section with Quick Add Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Duration (minutes) *',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                          Row(
                            children: [
                              _buildQuickAddButton('+15m', 15, isDark),
                              const SizedBox(width: 6),
                              _buildQuickAddButton('+30m', 30, isDark),
                              const SizedBox(width: 6),
                              _buildQuickAddButton('+45m', 45, isDark),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.timer, color: AppColors.orange),
                          suffixText: 'mins',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onChanged: (_) => _recalculateCalories(),
                        validator: (val) {
                          final duration = int.tryParse(val ?? '');
                          if (duration == null || duration <= 0) {
                            return 'Please enter a valid workout duration (> 0 mins)';
                          }
                          if (duration > 720) {
                            return 'Duration cannot exceed 720 mins (12 hours)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Calorie Burn Estimation Box & Manual Override
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.orange.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.local_fire_department, color: AppColors.orange),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Energy Expenditure',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Text(
                                      'Manual',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                      ),
                                    ),
                                    Switch(
                                      value: _isManualCalorieOverride,
                                      activeColor: AppColors.orange,
                                      onChanged: (val) {
                                        setState(() {
                                          _isManualCalorieOverride = val;
                                          if (!val) _recalculateCalories();
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _caloriesController,
                              enabled: _isManualCalorieOverride,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                              ),
                              decoration: InputDecoration(
                                labelText: _isManualCalorieOverride ? 'Manual Calorie Burn (kcal)' : 'Estimated Calorie Burn (MET Formula)',
                                suffixText: 'kcal',
                                filled: true,
                                fillColor: isDark ? AppColors.cardDark : Colors.white,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              validator: (val) {
                                final cals = double.tryParse(val ?? '');
                                if (cals == null || cals <= 0) {
                                  return 'Please enter a valid calorie burn value (> 0 kcal)';
                                }
                                if (cals > 5000) {
                                  return 'Calorie burn cannot exceed 5000 kcal';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Optional Notes Field
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        style: TextStyle(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Notes / Workout Details (Optional)',
                          prefixIcon: const Icon(Icons.notes, color: AppColors.blue),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          hintText: 'e.g. 5km pace, heavy leg day, felt energetic',
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _saveWorkout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 2,
                          ),
                          icon: Icon(isEditing ? Icons.check_circle : Icons.add_task),
                          label: Text(
                            isEditing ? 'Save Changes' : 'Log Workout',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAddButton(String label, int mins, bool isDark) {
    return InkWell(
      onTap: () => _addMinutes(mins),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primaryGreen.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryGreen,
          ),
        ),
      ),
    );
  }

  void _saveWorkout() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final duration = int.parse(_durationController.text);
    final calories = double.parse(_caloriesController.text);
    final notes = _notesController.text.trim().isEmpty ? null : _notesController.text.trim();

    double met = 4.0;
    if (_selectedPreset != null) {
      met = _selectedPreset!.getMetForIntensity(_selectedIntensity);
    }

    final start = _timestamp;
    final end = start.add(Duration(minutes: duration));

    final log = ExerciseLog(
      id: widget.existingLog?.id ?? '',
      activityName: name,
      durationMinutes: duration,
      caloriesBurned: calories,
      timestamp: _timestamp,
      category: _selectedCategory,
      intensity: _selectedIntensity,
      met: met,
      startTime: start,
      endTime: end,
      notes: notes,
    );

    Navigator.pop(context, log);
  }
}
