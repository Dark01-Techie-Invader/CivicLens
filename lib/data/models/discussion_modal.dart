import 'package:cloud_firestore/cloud_firestore.dart';

class DiscussionModel {
  final String id;
  final String title;
  final String authorName;
  final String authorId;
  final DateTime createdAt;
  final String category;

  DiscussionModel({
    required this.id,
    required this.title,
    required this.authorName,
    required this.authorId,
    required this.createdAt,
    this.category = "GENERAL",
  });

  // Convert Firestore Document to Dart Object
  factory DiscussionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return DiscussionModel(
      id: doc.id,
      title: data['title'] ?? 'UNTITLED_THREAD',
      authorName: data['authorName'] ?? 'UNKNOWN_AGENT',
      authorId: data['authorId'] ?? '',
      category: data['category'] ?? 'GENERAL',
      // Safely handle Firestore Timestamp to Dart DateTime
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Convert Dart Object to Map for Saving to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'authorName': authorName,
      'authorId': authorId,
      'createdAt': FieldValue.serverTimestamp(),
      'category': category,
    };
  }
}