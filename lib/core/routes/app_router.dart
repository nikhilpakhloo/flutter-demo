import 'package:go_router/go_router.dart';
import 'package:notes/features/home/home.dart';
import 'package:notes/features/home/profile.dart';
import 'package:flutter/cupertino.dart';

class AppRouter {

  static final GoRouter router = GoRouter(

    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => const CupertinoPage(
          child: HomeScreen()
        ),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => const CupertinoPage(
          child:  ProfileScreen()
        ),
      )
    ]
  );
}