import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class PrivacySecurityScreen extends ConsumerStatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  ConsumerState<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends ConsumerState<PrivacySecurityScreen> {
  final user = FirebaseAuth.instance.currentUser;

  // --- LOGIC: PASSWORD RESET ---
  Future<void> _sendPasswordReset() async {
    if (user?.email == null) return;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: user!.email!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Reset link sent to your email!")),
        );
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  // --- LOGIC: DELETE ACCOUNT ---
  Future<void> _handleDeleteAccount() async {
    try {
      // 1. Delete Firestore User Doc
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).delete();
      // 2. Delete Auth User
      await user?.delete();

      if (mounted) context.go('/login');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please log out and back in to verify identity before deleting.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text("Privacy & Security",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.orangeAccent, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
          builder: (context, snapshot) {
            final userData = snapshot.data?.data() as Map<String, dynamic>?;
            final bool isAnonymous = userData?['isAnonymous'] ?? false;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildSectionHeader("Account Security"),
                _buildSettingsTile(
                  icon: Icons.lock_reset_rounded,
                  title: "Change Password",
                  subtitle: "Update your login credentials",
                  onTap: _sendPasswordReset,
                ),
                _buildSettingsTile(
                  icon: Icons.phonelink_lock_rounded,
                  title: "Two-Factor Authentication",
                  subtitle: "Add an extra layer of security",
                  onTap: () {},
                ),

                const SizedBox(height: 30),
                _buildSectionHeader("Personal Privacy"),
                _buildSettingsTile(
                  icon: Icons.visibility_off_outlined,
                  title: "Anonymous Reporting",
                  subtitle: "Hide your identity on public reports",
                  trailing: Switch(
                    value: isAnonymous,
                    activeColor: Colors.orangeAccent,
                    onChanged: (val) async {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(user?.uid)
                          .update({'isAnonymous': val});
                    },
                  ),
                ),
                _buildSettingsTile(
                  icon: Icons.location_disabled_rounded,
                  title: "Location Privacy",
                  subtitle: "Manage GPS tracking settings",
                  onTap: () {},
                ),

                const SizedBox(height: 30),
                _buildSectionHeader("Data Management"),
                _buildSettingsTile(
                  icon: Icons.download_rounded,
                  title: "Download My Data",
                  subtitle: "Get a copy of your activity history",
                  onTap: () {},
                ),
                _buildSettingsTile(
                  icon: Icons.delete_forever_rounded,
                  title: "Delete Account",
                  subtitle: "Permanently erase your account and data",
                  isDestructive: true,
                  onTap: () => _showDeleteConfirmation(context),
                ),
              ],
            );
          }
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(title.toUpperCase(),
          style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: isDestructive ? Colors.redAccent : Colors.white70),
        title: Text(title, style: TextStyle(color: isDestructive ? Colors.redAccent : Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: Colors.white24, size: 18),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C2128),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Delete Account?", style: TextStyle(color: Colors.white)),
        content: const Text("This action cannot be undone. All your reports and community points will be permanently removed.",
            style: TextStyle(color: Colors.white70, fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.white38))),
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
              ),
              onPressed: _handleDeleteAccount,
              child: const Text("Delete Everything", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}