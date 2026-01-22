import 'package:flutter/material.dart';
import '../../../../data/models/issue_model.dart';

class StatusBadge extends StatelessWidget {
  final IssueStatus status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case IssueStatus.resolved: color = Colors.green; break;
      case IssueStatus.inProgress: color = Colors.orange; break;
      default: color = Colors.redAccent;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}