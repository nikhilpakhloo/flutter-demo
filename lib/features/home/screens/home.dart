import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});


  void gotosettings(BuildContext context){
    context.push('/settings' ,    extra: {
      'name':'nikhil',
      'age':22,
      'city':"Kangra"
      },
);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: 
            ElevatedButton(onPressed: ()=>gotosettings(context), child: Text('Go to Settings')) 
        )
      ),
    );
  }
}