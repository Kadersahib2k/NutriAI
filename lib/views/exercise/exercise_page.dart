import 'package:flutter/material.dart';

class ExercisePage extends StatelessWidget {
  const ExercisePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exercise Log')),
      body: const Center(
        child: Text('Exercise Screen', style: TextStyle(fontSize: 20)),
      ),
    );
  }
}
