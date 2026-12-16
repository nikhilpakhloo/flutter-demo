import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Center(
        child: Text('ProfileScreen'),
      ),
      appBar: AppBar(
        title: const Text('Profile Screen'),
        backgroundColor: Colors.indigoAccent,
      ),
    );
  }
}