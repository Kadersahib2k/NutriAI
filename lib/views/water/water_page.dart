import 'package:flutter/material.dart';

class WaterPage extends StatelessWidget {
  const WaterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Water Log')),
      body: const Center(
        child: Text('Water Screen', style: TextStyle(fontSize: 20)),
      ),
    );
  }
}
