import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/leaderboard_provider.dart';
import '../../../data/models/user_model.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboardAsync = ref.watch(leaderboardProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          "SQUAD HIERARCHY",
          style: TextStyle(
            fontSize: 12,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
            color: Colors.orangeAccent,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.orangeAccent, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: leaderboardAsync.when(
        data: (users) {
          if (users.isEmpty) return _buildEmptyState();

          final topThree = users.take(3).toList();
          final theRest = users.skip(3).toList();

          return Column(
            children: [
              _buildPodiumSection(topThree),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 8),
                child: Divider(color: Colors.white10, thickness: 1),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: theRest.length,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final user = theRest[index];
                    return _buildTacticalRankTile(index + 4, user);
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.orangeAccent, strokeWidth: 2),
        ),
        error: (err, stack) => Center(
          child: Text("LINK ERROR: $err",
              style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
        ),
      ),
    );
  }

  Widget _buildPodiumSection(List<UserModel> topThree) {
    return Container(
      height: 290, // Slightly taller for the pulse effect
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (topThree.length > 1) _buildPodiumUser(topThree[1], 2, const Color(0xFF00E5FF), 80),
          if (topThree.isNotEmpty) _buildPodiumUser(topThree[0], 1, Colors.orangeAccent, 110),
          if (topThree.length > 2) _buildPodiumUser(topThree[2], 3, Colors.amber, 75),
        ],
      ),
    );
  }

  Widget _buildPodiumUser(UserModel user, int rank, Color accentColor, double size) {
    double progress = (user.points % 30) / 30;
    if (user.points > 0 && user.points % 30 == 0) progress = 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // 1. PARTICLE PULSE EFFECT (Rank 1 Only)
            if (rank == 1) _buildPulseEffect(size, accentColor),

            // 2. OUTER ORBIT RING (Animated Sweep)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: progress),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => SizedBox(
                width: size + 24,
                height: size + 24,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 3,
                  color: accentColor,
                  backgroundColor: Colors.white.withOpacity(0.05),
                ),
              ),
            ),

            // 3. THE IDENTITY DISK
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                shape: BoxShape.circle,
                border: Border.all(color: accentColor.withOpacity(0.2), width: 1),
              ),
              child: Center(
                child: Text(
                  user.name.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    color: accentColor,
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),

            // 4. FLOATING RANK BADGE
            Positioned(
              bottom: -10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  "LVL ${(user.points ~/ 30) + 1}",
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 9),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Text(
          user.name.toUpperCase(),
          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        Text(
          "${user.points} XP",
          style: TextStyle(color: accentColor.withOpacity(0.6), fontFamily: 'monospace', fontSize: 9),
        ),
      ],
    );
  }

  // --- PULSE ANIMATION WIDGET ---
  Widget _buildPulseEffect(double size, Color color) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: 1.4),
      duration: const Duration(seconds: 2),
      curve: Curves.easeInOutSine,
      builder: (context, value, child) {
        return Container(
          width: size * value,
          height: size * value,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(1.5 - value), width: 2),
          ),
        );
      },
      onEnd: () {}, // Handled by repeating logic if converted to StatefulWidget
    );
  }

  Widget _buildTacticalRankTile(int rank, UserModel user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22).withOpacity(0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Text(rank.toString().padLeft(2, '0'),
            style: const TextStyle(fontFamily: 'monospace', color: Colors.white24)),
        title: Text(user.name.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 11)),
        trailing: Text("${user.points} XP",
            style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState() => const Center(child: Text("GRID EMPTY", style: TextStyle(color: Colors.white10)));
}