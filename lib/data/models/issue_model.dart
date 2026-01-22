import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum IssueStatus { pending, inProgress, resolved }

class IssueModel {
  final String id;
  final String title;
  final String description;
  final String category;
  // We make this non-nullable String to stop the 'String?' errors
  final String imageURL;
  final double latitude;
  final double longitude;
  final String userId;
  final String userName;
  final int upvotes;
  final List<String> upvotedBy;
  final IssueStatus status;
  final DateTime timestamp;

  IssueModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.imageURL, // Fixed: Only one declaration, and it's required
    required this.latitude,
    required this.longitude,
    required this.userId,
    required this.userName,
    this.upvotes = 0,
    this.upvotedBy = const [],
    this.status = IssueStatus.pending,
    required this.timestamp,
  });

  // --- TACTICAL HELPERS ---

  Color get statusColor {
    switch (status) {
      case IssueStatus.pending: return Colors.orangeAccent;
      case IssueStatus.inProgress: return Colors.blueAccent;
      case IssueStatus.resolved: return Colors.greenAccent;
    }
  }

  String get tacticalId => "#SPK-${id.length > 5 ? id.substring(0, 5).toUpperCase() : id}";

  bool get isNetworkImage => imageURL.startsWith('http');

  // --- FIRESTORE MAPPING ---

  factory IssueModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    // Helper to ensure we never get a null imageURL
    String parseImage(Map<String, dynamic> data) {
      return data['imageUrl']?.toString() ??
          data['imageURL']?.toString() ??
          data['imageData']?.toString() ?? "";
    }

    DateTime parseTimestamp(dynamic ts) {
      if (ts is Timestamp) return ts.toDate();
      if (ts is String) return DateTime.tryParse(ts) ?? DateTime.now();
      return DateTime.now();
    }

    return IssueModel(
      id: doc.id,
      title: data['title']?.toString() ?? 'Untitled Issue',
      description: data['description']?.toString() ?? 'No description provided',
      category: data['category']?.toString() ?? 'Other',
      imageURL: parseImage(data), // Always returns a String, never null
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      userId: data['userId']?.toString() ?? 'anonymous_user',
      userName: data['userName']?.toString() ?? 'User',
      upvotes: data['upvotes'] ?? 0,
      upvotedBy: data['upvotedBy'] is List ? List<String>.from(data['upvotedBy']) : [],
      status: IssueStatus.values.firstWhere(
            (e) => e.name == data['status'],
        orElse: () => IssueStatus.pending,
      ),
      timestamp: parseTimestamp(data['timestamp']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'imageUrl': imageURL,
      'latitude': latitude,
      'longitude': longitude,
      'userId': userId,
      'userName': userName,
      'upvotes': upvotes,
      'upvotedBy': upvotedBy,
      'status': status.name,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}