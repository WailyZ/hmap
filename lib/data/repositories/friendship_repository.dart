import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/friendship_model.dart';

class FriendshipRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> sendRequest(String fromUid, String toUid) async {
    // Check not already friends/pending
    final existing = await _db
        .collection('friendships')
        .where('user1', isEqualTo: fromUid)
        .where('user2', isEqualTo: toUid)
        .get();
    if (existing.docs.isNotEmpty) return;

    final existing2 = await _db
        .collection('friendships')
        .where('user1', isEqualTo: toUid)
        .where('user2', isEqualTo: fromUid)
        .get();
    if (existing2.docs.isNotEmpty) return;

    await _db.collection('friendships').add({
      'user1': fromUid,
      'user2': toUid,
      'status': 'pending',
      'createdAt': Timestamp.now(),
    });
  }

  Stream<List<FriendshipModel>> incomingRequests(String uid) {
    return _db
        .collection('friendships')
        .where('user2', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((s) => s.docs.map((d) => FriendshipModel.fromDoc(d)).toList());
  }

  Future<void> acceptRequest(String docId) async {
    await _db
        .collection('friendships')
        .doc(docId)
        .update({'status': 'accepted'});
  }

  Future<List<String>> getFriendUids(String uid) async {
    final q1 = await _db
        .collection('friendships')
        .where('user1', isEqualTo: uid)
        .where('status', isEqualTo: 'accepted')
        .get();
    final q2 = await _db
        .collection('friendships')
        .where('user2', isEqualTo: uid)
        .where('status', isEqualTo: 'accepted')
        .get();

    final uids = <String>[];
    for (final d in q1.docs) {
      uids.add((d.data())['user2'] as String);
    }
    for (final d in q2.docs) {
      uids.add((d.data())['user1'] as String);
    }
    return uids;
  }
}