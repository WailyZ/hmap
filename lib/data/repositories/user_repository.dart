import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/user_model.dart';

class UserRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(uid, doc.data()!);
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final query = await _db
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    final doc = query.docs.first;
    return UserModel.fromMap(doc.id, doc.data());
  }

  Future<void> createUser(String uid, String name, String email) async {
    await _db.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'photoUrl': null,
      'lat': null,
      'lng': null,
    });
  }

  Future<void> updateLocation(String uid, double lat, double lng) async {
    await _db.collection('users').doc(uid).update({'lat': lat, 'lng': lng});
  }

  Future<void> updateName(String uid, String name) async {
    await _db.collection('users').doc(uid).update({'name': name});
  }

  Future<String> uploadAvatar(String uid, File file) async {
    try {
      final ref = _storage.ref('avatars/$uid.jpg');
      final task = await ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await task.ref.getDownloadURL();
      await _db.collection('users').doc(uid).update({'photoUrl': url});
      return url;
    } catch (e) {
      rethrow;
    }
  }
}