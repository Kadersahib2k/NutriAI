import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';
import '../controllers/dashboard_controller.dart';

class WaterQuickAddButton extends StatefulWidget {
  final int amountMl;
  final String label;
  final VoidCallback? onLogged;

  const WaterQuickAddButton({
    super.key,
    required this.amountMl,
    required this.label,
    this.onLogged,
  });

  @override
  State<WaterQuickAddButton> createState() => _WaterQuickAddButtonState();
}

class _WaterQuickAddButtonState extends State<WaterQuickAddButton> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  bool _isLogging = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: OutlinedButton(
        onPressed: _isLogging
            ? null
            : () async {
                setState(() => _isLogging = true);
                try {
                  // Play quick tap shrink-and-grow scale animation
                  await _animController.forward();
                  await _animController.reverse();

                  // Write water log instantly to Firestore
                  await dashboardController.logWater(widget.amountMl);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Logged ${widget.amountMl} ml of water!'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }

                  if (widget.onLogged != null) {
                    widget.onLogged!();
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to log water: Please check connection or permissions.'),
                        backgroundColor: AppColors.error,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isLogging = false);
                  }
                }
              },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppColors.info.withValues(alpha: 0.35)),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _getVolumeIcon(widget.amountMl),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: const TextStyle(
                color: AppColors.info,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getVolumeIcon(int amount) {
    if (amount <= 150) {
      return const Icon(Icons.local_cafe_outlined, color: AppColors.info, size: 15);
    } else if (amount <= 300) {
      return const Icon(Icons.local_drink_outlined, color: AppColors.info, size: 15);
    } else if (amount <= 600) {
      return const Icon(Icons.local_drink_rounded, color: AppColors.info, size: 15);
    } else {
      return const Icon(Icons.opacity_rounded, color: AppColors.info, size: 15);
    }
  }
}
