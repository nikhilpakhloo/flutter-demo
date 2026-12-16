import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import 'package:notes/features/home/screens/home.dart';
import 'package:notes/features/profile/screens/profile.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',

    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => const CupertinoPage(
          child: HomeScreen(),
        ),
      ),

      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => const CupertinoPage(
          child: ProfileScreen(),
        ),
      ),
    ],
  );
}