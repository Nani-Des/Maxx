import 'package:flutter/material.dart';

class PalleterTasksScreen extends StatelessWidget {
  const PalleterTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Palleter Tasks')),
      body: Center(
        child: ElevatedButton(
          child: const Text('Create Palleter Report'),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Open palleter report form (TODO)')),
            );
          },
        ),
      ),
    );
  }
}
