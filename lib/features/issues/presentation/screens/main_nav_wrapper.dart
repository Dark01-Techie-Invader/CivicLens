import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/tech_navbar.dart';

class MainNavWrapper extends StatefulWidget {
  final Widget child;

  const MainNavWrapper({super.key, required this.child});

  @override
  State<MainNavWrapper> createState() => _MainNavWrapperState();
}

class _MainNavWrapperState extends State<MainNavWrapper> {

  int _getSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;

    // Updated Index Logic for 5 items
    if (location == '/map') return 0; // Map is the new "Primary" tab
    if (location == '/') return 1;    // Home
    if (location.startsWith('/leaderboard')) return 2;
    if (location.startsWith('/talk')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 1; // Default to Home if location is unknown
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/map');
        break;
      case 1:
        context.go('/');
        break;
      case 2:
        context.go('/leaderboard');
        break;
      case 3:
        context.go('/talk');
        break;
      case 4:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: widget.child,
      bottomNavigationBar: TechNavbar(
        currentIndex: _getSelectedIndex(context),
        onTap: (index) => _onItemTapped(index, context),
      ),
    );
  }
}