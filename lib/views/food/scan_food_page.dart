import 'package:flutter/material.dart';

class ScanFoodPage extends StatelessWidget {
  const ScanFoodPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Food')),
      body: const Center(
        child: Text('Scan Food Screen (Coming Soon)', style: TextStyle(fontSize: 20)),
      ),
    );
  }
}
