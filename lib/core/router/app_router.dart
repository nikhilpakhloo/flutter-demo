import 'package:go_router/go_router.dart';
import 'package:flutter/cupertino.dart';
import 'package:notes/features/home/screens/home.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) =>
            const CupertinoPage(child: HomeScreen()),
      ),
    ],
  );
}
