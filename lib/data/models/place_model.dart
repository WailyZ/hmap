import 'package:cloud_firestore/cloud_firestore.dart';

class PlaceModel {
  final String id;
  final String name;
  final String description;
  final double lat;
  final double lng;
  final String createdBy;
  final String icon;
  final String? photoUrl;
  final List<String> pros;
  final List<String> cons;
  final String extraInfo;
  final DateTime createdAt;

  PlaceModel({
    required this.id,
    required this.name,
    required this.description,
    required this.lat,
    required this.lng,
    required this.createdBy,
    required this.icon,
    this.photoUrl,
    required this.pros,
    required this.cons,
    required this.extraInfo,
    required this.createdAt,
  });

  factory PlaceModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PlaceModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      lat: (data['lat'] as num).toDouble(),
      lng: (data['lng'] as num).toDouble(),
      createdBy: data['createdBy'] ?? '',
      icon: data['icon'] ?? '📍',
      photoUrl: data['photoUrl'] as String?,
      pros: List<String>.from(data['pros'] ?? []),
      cons: List<String>.from(data['cons'] ?? []),
      extraInfo: data['extraInfo'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'lat': lat,
      'lng': lng,
      'createdBy': createdBy,
      'icon': icon,
      'photoUrl': photoUrl,
      'pros': pros,
      'cons': cons,
      'extraInfo': extraInfo,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}