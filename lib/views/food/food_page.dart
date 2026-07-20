import 'package:flutter/material.dart';

class FoodPage extends StatelessWidget {
  const FoodPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Food Log')),
      body: const Center(
        child: Text('Food Screen', style: TextStyle(fontSize: 20)),
      ),
    );
  }
}
