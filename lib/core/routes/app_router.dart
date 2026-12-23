import 'package:go_router/go_router.dart';
import 'package:flutter/cupertino.dart';
import 'package:notes/features/home/screens/home.dart';
import 'package:notes/features/settings/screens/settings.dart';
class AppRouter {
 static final GoRouter router = GoRouter(
  initialLocation: "/",
  routes: [
    GoRoute(
      path: '/',
      pageBuilder:(context, state) => const CupertinoPage(
        child: HomeScreen()
      ),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder:(context, state) { 
        final data = state.extra as Map<String, dynamic>;
        return CupertinoPage(
        child: SettingsScreen(
           name: data['name'],
           age: data['age'],
           city: data['city'],
        )
      );
      },
    ),
  ]

 );

}
