import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../models/ai_user_context.dart';
import '../../services/ai/ai_nutrition_analysis_engine.dart';
import '../../services/ai/user_context_builder_service.dart';

class AINutritionAnalysisPage extends StatefulWidget {
  const AINutritionAnalysisPage({super.key});

  @override
  State<AINutritionAnalysisPage> createState() => _AINutritionAnalysisPageState();
}

class _AINutritionAnalysisPageState extends State<AINutritionAnalysisPage> {
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();
  
  AIUserContext? _userContext;
  NutritionHealthReport? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalysisReport();
  }

  Future<void> _loadAnalysisReport() async {
    setState(() {
      _isLoading = true;
    });

    final context = await _contextBuilder.buildContext();
    final report = AINutritionAnalysisEngine.analyzeTodayNutrition(userContext: context);

    if (mounted) {
      setState(() {
        _userContext = context;
        _report = report;
        _isLoading = false;
      });
    }
  }

  Color _getSeverityColor(DiagnosticSeverity severity) {
    switch (severity) {
      case DiagnosticSeverity.success:
        return AppColors.primaryGreen;
      case DiagnosticSeverity.warning:
        return AppColors.warning;
      case DiagnosticSeverity.alert:
        return AppColors.red;
    }
  }

  IconData _getSeverityIcon(DiagnosticSeverity severity) {
    switch (severity) {
      case DiagnosticSeverity.success:
        return Icons.check_circle_rounded;
      case DiagnosticSeverity.warning:
        return Icons.warning_amber_rounded;
      case DiagnosticSeverity.alert:
        return Icons.error_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final r = _report;
    final ctx = _userContext;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Daily Nutrition Analysis',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.info),
            onPressed: _loadAnalysisReport,
          ),
        ],
      ),
      body: _isLoading || r == null || ctx == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primaryGreen),
                  SizedBox(height: 16),
                  Text('Analyzing today’s nutrition intake...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Health Score Hero Badge
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                            : [const Color(0xFFE8F8F0), Colors.white],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
                      border: Border.all(
                        color: AppColors.primaryGreen.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryGreen.withValues(alpha: 0.15),
                            border: Border.all(color: AppColors.primaryGreen, width: 3),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${r.healthScore}',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                                const Text(
                                  '/ 100',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  r.healthScore >= 80 ? 'Optimal Score' : 'Action Required',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                r.summaryTitle,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.summaryNarrative,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Nutrition Breakdown Metrics Grid
                  const Text(
                    'Nutrient & Hydration Balance',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.8,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: [
                      _buildMetricCard(
                        'Calories',
                        '${r.totalCalories.round()} / ${ctx.targetCalories.round()} kcal',
                        AppColors.orange,
                        Icons.local_fire_department_rounded,
                        isDark,
                      ),
                      _buildMetricCard(
                        'Protein',
                        '${r.totalProtein.round()}g / 130g target',
                        AppColors.primaryGreen,
                        Icons.fitness_center_rounded,
                        isDark,
                      ),
                      _buildMetricCard(
                        'Sugar Intake',
                        '${r.totalSugar.round()}g (Limit 35g)',
                        r.totalSugar > 35 ? AppColors.red : AppColors.info,
                        Icons.cookie_rounded,
                        isDark,
                      ),
                      _buildMetricCard(
                        'Hydration',
                        '${r.totalWater} / ${ctx.targetWaterMl} ml',
                        AppColors.info,
                        Icons.water_drop_rounded,
                        isDark,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Diagnostic Findings Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Diagnostic Findings',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${r.findings.length} Analysis Items',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Diagnostic Item Cards
                  ...r.findings.map((item) => _buildFindingCard(item, isDark)),

                  const SizedBox(height: 20),

                  // Ask AI Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final dynamicPrompt = 'How can I improve my nutrition analysis score of ${r.healthScore.round()} based on: ${r.summaryTitle}?';
                        context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent(dynamicPrompt)}');
                      },
                      icon: const Icon(Icons.psychology_rounded, color: Colors.white),
                      label: const Text('Ask AI Coach How To Improve', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildMetricCard(String title, String value, Color color, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFindingCard(DiagnosticFinding finding, bool isDark) {
    final color = _getSeverityColor(finding.severity);
    final icon = _getSeverityIcon(finding.severity);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(18),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      finding.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        finding.severity.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  finding.description,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '💡 Recommendation: ${finding.recommendation}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
