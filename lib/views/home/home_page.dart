import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Home Screen', style: TextStyle(fontSize: 20)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => context.push('/food'), child: const Text('Food Log')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => context.push('/water'), child: const Text('Water Log')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => context.push('/exercise'), child: const Text('Exercise Log')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => context.push('/progress'), child: const Text('Progress Tracking')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => context.push('/settings'), child: const Text('Settings')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => context.push('/ai-chat'), child: const Text('AI Chat')),
            ],
          ),
        ),
      ),
    );
  }
}
