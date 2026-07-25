import 'package:flutter/material.dart';
import '../../widgets/app_bottom_nav_bar.dart';

class AIChatPage extends StatelessWidget {
  const AIChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Coach')),
      body: const Center(
        child: Text('AI Coach Chat Screen', style: TextStyle(fontSize: 20)),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/ai-chat'),
    );
  }
}
