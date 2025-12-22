import 'package:flutter/material.dart';

class OperatorTasksScreen extends StatelessWidget {
  const OperatorTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Operator Tasks')),
      body: Center(
        child: ElevatedButton(
          child: const Text('Create Maintenance Report'),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Open maintenance report form (TODO)')),
            );
          },
        ),
      ),
    );
  }
}
