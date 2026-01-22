import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/issue_model.dart';
import '../../features/auth/presentation/providers/auth_state_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/issues/presentation/screens/Privacy_Security_screen.dart';
import '../../features/issues/presentation/screens/comment_screen.dart';
import '../../features/issues/presentation/screens/home_screen.dart';
import '../../features/issues/presentation/screens/intro_screen.dart';
import '../../features/issues/presentation/screens/report_issue_screen.dart';
import '../../features/issues/presentation/screens/my_report_screen.dart';
import '../../features/issues/presentation/screens/signup_screen.dart';
import '../../features/issues/presentation/screens/splash_screen.dart';
import '../../features/leaderboard/screens/leaderboard_screen.dart';
import '../../features/profile/presentations/screens/profile_screen.dart';
import '../../features/issues/presentation/screens/main_nav_wrapper.dart';
import '../../features/issues/presentation/screens/DiscussionScreen.dart';
import '../../features/issues/presentation/screens/issue_detail_screen.dart';
// ADD THIS IMPORT (Adjust path based on where you saved the map screen)
import '../../features/issues/presentation/screens/map_grid_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/intro',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isAuthenticated = authState.value != null;
      final isLoading = authState.isLoading;
      final location = state.matchedLocation;

      if (isLoading) return null;

      // 1. If NOT logged in, let them access public screens
      if (!isAuthenticated) {
        // If they are trying to reach a protected route, send to login or intro
        final isPublic = location == '/login' ||
            location == '/signup' ||
            location == '/intro' ||
            location == '/splash';
        return isPublic ? null : '/intro';
      }

      // 2. If IS logged in, prevent them from seeing auth/intro screens
      if (isAuthenticated) {
        if (location == '/login' ||
            location == '/signup' ||
            location == '/intro' || // Added intro here
            location == '/splash') {
          return '/'; // Send to Home
        }
      }

      return null;
    },
    routes: [
      // --- PUBLIC ROUTES ---
      GoRoute(path: '/intro', name: 'intro', builder: (context, state) => const IntroScreen()),
      GoRoute(path: '/splash', name: 'splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', name: 'login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', name: 'signup', builder: (context, state) => const SignupScreen()),

      // --- MAIN APP (With Bottom Navbar) ---
      ShellRoute(
        builder: (context, state, child) => MainNavWrapper(child: child),
        routes: [
          GoRoute(path: '/', name: 'home', builder: (context, state) => const HomeScreen()),
          // ADDED MAP HERE SO IT HAS THE BOTTOM NAVBAR
          GoRoute(path: '/map', name: 'map', builder: (context, state) => const MapGridScreen()),
          GoRoute(path: '/leaderboard', name: 'leaderboard', builder: (context, state) => const LeaderboardScreen()),
          GoRoute(path: '/talk', name: 'talk', builder: (context, state) => const CommunityTalkScreen()),
          GoRoute(path: '/profile', name: 'profile', builder: (context, state) => const ProfileScreen()),
        ],
      ),

      // --- PROTECTED FULL SCREEN ROUTES (No Navbar) ---
      GoRoute(path: '/report', name: 'report', builder: (context, state) => const ReportIssueScreen()),
      GoRoute(path: '/my-reports', name: 'my-reports', builder: (context, state) => const MyReportsScreen()),

      GoRoute(
        path: '/details',
        name: 'details',
        builder: (context, state) {
          final issue = state.extra as IssueModel;
          return IssueDetailScreen(issue: issue);
        },
      ),

      GoRoute(
        path: '/comments',
        name: 'comments',
        builder: (context, state) {
          final issue = state.extra as IssueModel;
          return CommentsScreen(issue: issue);
        },
      ),
      GoRoute(
        path: '/privacy-security',
        builder: (context, state) => const PrivacySecurityScreen(),
      ),
    ],

    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      body: Center(
          child: Text(
              "PAGE NOT FOUND: ${state.uri}",
              style: const TextStyle(color: Colors.orangeAccent)
          )
      ),
    ),
  );
});