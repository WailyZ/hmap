class AppConstants {
  static const String mapboxAccessTokenKey = 'ACCESS_TOKEN';
  static const String mapboxAccessToken = String.fromEnvironment(
    mapboxAccessTokenKey,
    defaultValue: '',
  );
  static const String directionsBaseUrl =
      'https://api.mapbox.com/directions/v5/mapbox';

  static const List<String> placeIcons = [
    '📍', '⭐', '🏠', '☕', '🍽️', '🌳',
    '🏪', '🏋️', '🎭', '🏖️', '🏥', '📚',
  ];
}