import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';


import '../providers/issues_controller.dart';
import '../widgets/issue_card.dart';
import '../widgets/settings_drawer.dart';

final categoryFilterProvider = StateProvider<String>((ref) => 'All');

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issuesAsync = ref.watch(feedStreamProvider);
    final selectedCategory = ref.watch(categoryFilterProvider);
    final categories = ['All', 'Roads', 'Water', 'Waste', 'Safety', 'Lights'];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      extendBody: true, // Allows content to flow behind the FAB/Navbar smoothly
      endDrawer: const TacticalSettingsDrawer(),
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Civic Lens",
              style: TextStyle(
                letterSpacing: 2,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                fontSize: 14,
              ),
            ),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  "LIVE FEED ACTIVE",
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 10,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.tune_rounded, color: Colors.orangeAccent, size: 22),
              onPressed: () {
                HapticFeedback.mediumImpact();
                Scaffold.of(context).openEndDrawer();
              },
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      // SafeArea ensures the Category Bar doesn't sit behind the AppBar
      body: SafeArea(
        bottom: false, // We handle bottom padding manually in the ListView
        child: Column(
          children: [
            _buildCategoryBar(ref, categories, selectedCategory),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Divider(color: Colors.white10, height: 1),
            ),
            Expanded(
              child: issuesAsync.when(
                data: (issues) {
                  final filtered = selectedCategory == 'All'
                      ? issues
                      : issues.where((i) =>
                  i.category.toLowerCase() == selectedCategory.toLowerCase()
                  ).toList();

                  if (filtered.isEmpty) {
                    return _buildEmptyState(selectedCategory);
                  }

                  return RefreshIndicator(
                    color: Colors.orangeAccent,
                    backgroundColor: const Color(0xFF161B22),
                    onRefresh: () async => ref.refresh(feedStreamProvider),
                    child: ListView.builder(
                      // BOTTOM PADDING (120): Ensures reports clear the TechNavbar
                      padding: const EdgeInsets.fromLTRB(16, 15, 16, 120),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: IssueCard(
                            key: ValueKey(filtered[index].id),
                            issue: filtered[index],
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.orangeAccent),
                ),
                error: (err, stack) => _buildErrorState(ref, err.toString()),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90.0),
        child: FloatingActionButton.extended(
          onPressed: () {
            HapticFeedback.heavyImpact();
            context.push('/report');
          },
          backgroundColor: Colors.orangeAccent,
          elevation: 4,
          icon: const Icon(Icons.add_a_photo_rounded, color: Colors.black),
          label: const Text(
            "SUBMIT REPORT",
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  // Rest of your helper methods (_buildCategoryBar, _buildEmptyState, _buildErrorState)...
  // (Keep them exactly as they were in your provided code)

  Widget _buildCategoryBar(WidgetRef ref, List<String> categories, String selected) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selected == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(categoryFilterProvider.notifier).state = category;
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.orangeAccent : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? Colors.orangeAccent : Colors.white12,
                  ),
                ),
                child: Center(
                  child: Text(
                    category.toUpperCase(),
                    style: TextStyle(
                      color: isSelected ? Colors.black : Colors.white60,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(String category) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.radar_rounded, color: Colors.white.withOpacity(0.05), size: 80),
          const SizedBox(height: 16),
          Text(
            "NO REPORTS IN ${category.toUpperCase()}",
            style: const TextStyle(
              color: Colors.white24,
              fontSize: 11,
              letterSpacing: 2,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(WidgetRef ref, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.redAccent, size: 40),
            const SizedBox(height: 16),
            const Text(
              "SIGNAL LOST",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 10, fontFamily: 'monospace'),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => ref.refresh(feedStreamProvider),
              icon: const Icon(Icons.refresh, color: Colors.orangeAccent, size: 18),
              label: const Text("RETRY CONNECTION", style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
            )
          ],
        ),
      ),
    );
  }
}