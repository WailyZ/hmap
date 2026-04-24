import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/place_model.dart';

class PlaceRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String?> uploadPlacePhoto(String uniqueId, File file) async {
    try {
      // Путь должен существовать — создаём уникальный ref
      final ref = _storage.ref('places/$uniqueId.jpg');
      final task = await ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      return await task.ref.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addPlace({
    required PlaceModel place,
    required List<String> visibleToUids,
  }) async {
    final docRef = _db.collection('places').doc();

    final map = {
      'name': place.name,
      'description': place.description,
      'lat': place.lat,
      'lng': place.lng,
      'createdBy': place.createdBy,
      'icon': place.icon,
      'photoUrl': place.photoUrl,
      'pros': place.pros,
      'cons': place.cons,
      'extraInfo': place.extraInfo,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await docRef.set(map);

    final batch = _db.batch();
    for (final uid in visibleToUids) {
      final visRef = _db.collection('place_visibility').doc();
      batch.set(visRef, {'placeId': docRef.id, 'userId': uid});
    }
    await batch.commit();
  }

  Future<List<PlaceModel>> getMyPlaces(String uid) async {
    final query = await _db
        .collection('places')
        .where('createdBy', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .get();
    return query.docs.map((d) => PlaceModel.fromDoc(d)).toList();
  }

  Future<List<PlaceModel>> getVisiblePlaces(String uid) async {
    final visQuery = await _db
        .collection('place_visibility')
        .where('userId', isEqualTo: uid)
        .get();

    final placeIds = visQuery.docs
        .map((d) => (d.data())['placeId'] as String)
        .toSet()
        .toList();

    if (placeIds.isEmpty) return [];

    final places = <PlaceModel>[];
    for (var i = 0; i < placeIds.length; i += 10) {
      final chunk = placeIds.sublist(
        i,
        (i + 10) > placeIds.length ? placeIds.length : (i + 10),
      );
      final q = await _db
          .collection('places')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      places.addAll(q.docs.map((d) => PlaceModel.fromDoc(d)));
    }
    return places;
  }

  Future<void> deletePlace(String placeId) async {
    await _db.collection('places').doc(placeId).delete();
    final vis = await _db
        .collection('place_visibility')
        .where('placeId', isEqualTo: placeId)
        .get();
    final batch = _db.batch();
    for (final d in vis.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }
}