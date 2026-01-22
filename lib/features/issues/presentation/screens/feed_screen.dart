import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/issues_controller.dart';
import '../widgets/issue_card.dart';
import '../widgets/issue_card_skeleton.dart';
import '../widgets/settings_drawer.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issuesAsync = ref.watch(feedStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      // Drawer renamed to something simpler
      endDrawer: const TacticalSettingsDrawer(),
      body: RefreshIndicator(
        color: Colors.orangeAccent,
        backgroundColor: const Color(0xFF161B22),
        onRefresh: () async => ref.refresh(feedStreamProvider),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // --- Friendly App Bar ---
            SliverAppBar(
              floating: true,
              snap: true,
              expandedHeight: 100.0,
              backgroundColor: const Color(0xFF0A0E14),
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: false,
                titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                title: const Text(
                  "Community Feed",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              actions: [
                Builder(
                  builder: (context) => IconButton(
                    onPressed: () => Scaffold.of(context).openEndDrawer(),
                    icon: const Icon(Icons.tune_rounded, color: Colors.white70),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),

            // --- Issues Content ---
            issuesAsync.when(
              data: (issues) {
                if (issues.isEmpty) {
                  return const SliverFillRemaining(
                    child: _EmptyFeedState(),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) => IssueCard(issue: issues[index]),
                      childCount: issues.length,
                    ),
                  ),
                );
              },
              loading: () => SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => const IssueCardSkeleton(),
                    childCount: 3,
                  ),
                ),
              ),
              error: (err, stack) => SliverFillRemaining(
                child: _buildErrorState(err.toString(), ref),
              ),
            ),
          ],
        ),
      ),

      // --- Floating Action Button (Simple Label) ---
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 10.0),
        child: FloatingActionButton.extended(
          onPressed: () => context.push('/report'),
          icon: const Icon(Icons.add_photo_alternate_rounded, color: Colors.black),
          label: const Text("New Report",
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.orangeAccent,
          elevation: 8,
        ),
      ),
    );
  }

  Widget _buildErrorState(String error, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded, color: Colors.white24, size: 40),
          const SizedBox(height: 16),
          const Text("Couldn't refresh the feed",
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          TextButton(
            onPressed: () => ref.refresh(feedStreamProvider),
            child: const Text("Try Again", style: TextStyle(color: Colors.orangeAccent)),
          )
        ],
      ),
    );
  }
}

// --- Friendly Empty State ---
class _EmptyFeedState extends StatelessWidget {
  const _EmptyFeedState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.check_circle_outline_rounded, size: 60, color: Colors.white10),
        const SizedBox(height: 24),
        const Text(
          "All Clear",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white24,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "No issues reported in your area yet.",
          style: TextStyle(color: Colors.white10, fontSize: 14),
        ),
      ],
    );
  }
}