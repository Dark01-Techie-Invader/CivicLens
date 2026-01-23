import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:confetti/confetti.dart';
import '../providers/leaderboard_provider.dart';
import '../../../data/models/user_model.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _celebrateIfWinner(List<UserModel> users) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (users.isNotEmpty && currentUser != null) {
      // Check if the current user is at Rank #1
      if (users[0].uid == currentUser.uid) {
        _confettiController.play();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.orangeAccent, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          leaderboardAsync.when(
            data: (users) {
              if (users.isEmpty) return const Center(child: Text("GRID EMPTY", style: TextStyle(color: Colors.white10)));

              // Trigger celebration logic
              _celebrateIfWinner(users);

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
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.orangeAccent, strokeWidth: 2)),
            error: (err, stack) => Center(child: Text("LINK ERROR: $err", style: const TextStyle(color: Colors.redAccent, fontSize: 10))),
          ),

          // --- CONFETTI LAYER ---
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [Colors.orangeAccent, Colors.white, Colors.yellow],
              gravity: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumSection(List<UserModel> topThree) {
    return Container(
      height: 310,
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (topThree.length > 1) _buildPodiumUser(topThree[1], 2, const Color(0xFFE0E0E0), 80),
          if (topThree.isNotEmpty) _buildPodiumUser(topThree[0], 1, Colors.orangeAccent, 110),
          if (topThree.length > 2) _buildPodiumUser(topThree[2], 3, const Color(0xFF8C5233), 75),
        ],
      ),
    );
  }

  Widget _buildPodiumUser(UserModel user, int rank, Color accentColor, double size) {
    double progress = (user.reputation % 30) / 30;
    if (user.reputation > 0 && user.reputation % 30 == 0) progress = 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: rank == 1 ? -40 : -25,
              child: ShimmeringCrown(
                rank: rank,
                color: accentColor,
                size: rank == 1 ? 45 : 30,
              ),
            ),
            if (rank == 1) _buildPulseEffect(size, accentColor),
            SizedBox(
              width: size + 24,
              height: size + 24,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 3,
                color: accentColor,
                backgroundColor: Colors.white.withOpacity(0.05),
              ),
            ),
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                shape: BoxShape.circle,
                border: Border.all(color: accentColor.withOpacity(0.4), width: 1.5),
              ),
              child: Center(
                child: Text(
                  user.name.isNotEmpty ? user.name.substring(0, 1).toUpperCase() : "?",
                  style: TextStyle(color: accentColor, fontSize: size * 0.4, fontWeight: FontWeight.w900),
                ),
              ),
            ),
            Positioned(
              bottom: -10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(2)),
                child: Text(
                  "LVL ${(user.reputation ~/ 30) + 1}",
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 9),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Text(user.name.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        Text("${user.reputation} XP", style: TextStyle(color: accentColor.withOpacity(0.6), fontFamily: 'monospace', fontSize: 9)),
      ],
    );
  }

  Widget _buildPulseEffect(double size, Color color) {
    return Container(
      width: size * 1.2,
      height: size * 1.2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(0.3), width: 2),
      ),
    );
  }

  Widget _buildTacticalRankTile(int rank, UserModel user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: const Color(0xFF161B22).withOpacity(0.4), borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: Text(rank.toString().padLeft(2, '0'), style: const TextStyle(fontFamily: 'monospace', color: Colors.white24)),
        title: Text(user.name.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 11)),
        trailing: Text("${user.reputation} XP", style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class ShimmeringCrown extends StatefulWidget {
  final int rank;
  final Color color;
  final double size;
  const ShimmeringCrown({super.key, required this.rank, required this.color, required this.size});

  @override
  State<ShimmeringCrown> createState() => _ShimmeringCrownState();
}

class _ShimmeringCrownState extends State<ShimmeringCrown> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _shimmer = Tween<double>(begin: 0.85, end: 1.15).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, child) {
        if (widget.rank == 1) {
          return Transform.scale(
            scale: _shimmer.value,
            child: Icon(
              Icons.workspace_premium_rounded,
              size: widget.size,
              color: widget.color,
              shadows: [Shadow(color: widget.color.withOpacity(0.6 * _shimmer.value), blurRadius: 20 * _shimmer.value)],
            ),
          );
        } else if (widget.rank == 2) {
          return ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFB0BEC5), Colors.white, Color(0xFF78909C)],
            ).createShader(bounds),
            child: Icon(Icons.workspace_premium_rounded, size: widget.size, color: Colors.white),
          );
        } else {
          return Icon(Icons.workspace_premium_rounded, size: widget.size, color: widget.color);
        }
      },
    );
  }
}