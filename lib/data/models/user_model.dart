class UserModel {
  final String uid;
  final String name;
  final String username;
  final String dob;
  final int points;
  final int totalReports;

  UserModel({
    required this.uid,
    required this.name,
    required this.username,
    required this.dob,
    this.points = 0,
    this.totalReports = 0,
  });

  /// Factory to safely convert Firestore data to our Model
  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      uid: id,
      name: map['name']?.toString() ?? 'AGENT_UNKNOWN',
      username: map['username']?.toString() ?? 'NEW_MEMBER',
      dob: map['dob']?.toString() ?? 'NOT_SET',
      // Safe parsing for integers to prevent type errors
      points: (map['points'] is int)
          ? map['points']
          : int.tryParse(map['points']?.toString() ?? '0') ?? 0,
      totalReports: (map['totalReports'] is int)
          ? map['totalReports']
          : int.tryParse(map['totalReports']?.toString() ?? '0') ?? 0,
    );
  }

  /// Helper to convert Model back to Map for saving to Firestore
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'username': username,
      'dob': dob,
      'points': points,
      'totalReports': totalReports,
    };
  }
}