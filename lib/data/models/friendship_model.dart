import 'package:cloud_firestore/cloud_firestore.dart';

class FriendshipModel {
  final String id;
  final String user1;
  final String user2;
  final String status;
  final DateTime createdAt;

  FriendshipModel({
    required this.id,
    required this.user1,
    required this.user2,
    required this.status,
    required this.createdAt,
  });

  factory FriendshipModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FriendshipModel(
      id: doc.id,
      user1: data['user1'] ?? '',
      user2: data['user2'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user1': user1,
      'user2': user2,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}