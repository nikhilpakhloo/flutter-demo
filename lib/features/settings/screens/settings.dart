import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  final String name;
  final int age;
  final String city;

  const SettingsScreen({
    super.key,
    required this.name,
    required this.age,
    required this.city,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Name: $name'),
            Text('Age: $age'),
            Text('City: $city'),
          ],
        ),
      ),
    );
  }
}