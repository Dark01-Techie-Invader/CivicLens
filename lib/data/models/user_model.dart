import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String username;
  final String dob;
  final int reputation;
  final int totalReports;

  UserModel({
    required this.uid,
    required this.name,
    required this.username,
    required this.dob,
    this.reputation = 0,
    this.totalReports = 0,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      uid: id,
      name: map['name']?.toString() ?? 'AGENT UNKNOWN',
      username: map['username']?.toString() ?? 'NEW MEMBER',
      dob: map['dob']?.toString() ?? 'NOT_SET',
      // Safe parsing: looks for 'reputation' in your Firestore document
      reputation: (map['reputation'] is int)
          ? map['reputation']
          : int.tryParse(map['reputation']?.toString() ?? '0') ?? 0,
      totalReports: (map['totalReports'] is int)
          ? map['totalReports']
          : int.tryParse(map['totalReports']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'username': username,
      'dob': dob,
      'reputation': reputation,
      'totalReports': totalReports,
    };
  }
}