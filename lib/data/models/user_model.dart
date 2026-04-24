class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final double? lat;
  final double? lng;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.lat,
    this.lng,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'] as String?,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'lat': lat,
      'lng': lng,
    };
  }

  UserModel copyWith({
    String? name,
    String? photoUrl,
    double? lat,
    double? lng,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      photoUrl: photoUrl ?? this.photoUrl,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
    );
  }
}