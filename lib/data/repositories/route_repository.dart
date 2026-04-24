import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/route_result.dart';
import '../../core/constants.dart';

class RouteRepository {
  Future<RouteResult?> getRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    required String profile, // driving, walking, cycling
  }) async {
    final token = AppConstants.mapboxAccessToken;
    final url =
        '${AppConstants.directionsBaseUrl}/$profile/$fromLng,$fromLat;$toLng,$toLat'
        '?alternatives=false&geometries=geojson&steps=false&access_token=$token';

    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = data['routes'] as List?;
    if (routes == null || routes.isEmpty) return null;

    final route = routes.first as Map<String, dynamic>;
    final distanceM = (route['distance'] as num).toDouble();
    final durationS = (route['duration'] as num).toDouble();
    final geometry = route['geometry'] as Map<String, dynamic>;
    final coords = (geometry['coordinates'] as List)
        .map((c) => [
      (c[0] as num).toDouble(),
      (c[1] as num).toDouble(),
    ])
        .toList();

    return RouteResult(
      distanceKm: distanceM / 1000,
      durationSeconds: durationS,
      coordinates: coords,
    );
  }

  Future<Map<String, RouteResult?>> getAllProfiles({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) async {
    final results = await Future.wait([
      getRoute(
          fromLat: fromLat,
          fromLng: fromLng,
          toLat: toLat,
          toLng: toLng,
          profile: 'driving'),
      getRoute(
          fromLat: fromLat,
          fromLng: fromLng,
          toLat: toLat,
          toLng: toLng,
          profile: 'walking'),
      getRoute(
          fromLat: fromLat,
          fromLng: fromLng,
          toLat: toLat,
          toLng: toLng,
          profile: 'cycling'),
    ]);

    return {
      'driving': results[0],
      'walking': results[1],
      'cycling': results[2],
      'bus': results[0], // bus uses driving result
    };
  }
}