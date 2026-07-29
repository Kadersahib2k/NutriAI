import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../utils/ai_error_handler.dart';

class AIErrorBanner extends StatelessWidget {
  final AIErrorResult error;
  final VoidCallback? onRetry;

  const AIErrorBanner({
    super.key,
    required this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: error.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: error.color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: error.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(error.icon, color: error.color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: error.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  error.message,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
          ),
          if (error.canRetry && onRetry != null) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh_rounded, size: 14, color: error.color),
              label: Text(
                'Retry',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: error.color),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
