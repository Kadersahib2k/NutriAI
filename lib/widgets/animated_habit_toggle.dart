import 'package:flutter/material.dart';

class AnimatedHabitToggle extends StatelessWidget {
  final bool isCompleted;
  final ValueChanged<bool> onToggle;
  final Color activeColor;
  final double size;

  const AnimatedHabitToggle({
    super.key,
    required this.isCompleted,
    required this.onToggle,
    this.activeColor = const Color(0xFF10B981),
    this.size = 28.0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onToggle(!isCompleted),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isCompleted ? activeColor : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: isCompleted ? activeColor : Colors.grey.withValues(alpha: 0.5),
            width: 2.0,
          ),
          boxShadow: isCompleted
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) {
              return ScaleTransition(scale: animation, child: child);
            },
            child: isCompleted
                ? Icon(
                    Icons.check_rounded,
                    key: const ValueKey('checked'),
                    color: Colors.white,
                    size: size * 0.6,
                  )
                : Icon(
                    Icons.add_rounded,
                    key: const ValueKey('unchecked'),
                    color: Colors.grey,
                    size: size * 0.5,
                  ),
          ),
        ),
      ),
    );
  }
}
