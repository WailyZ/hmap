class RouteResult {
  final double distanceKm;
  final double durationSeconds;
  final List<List<double>> coordinates;

  RouteResult({
    required this.distanceKm,
    required this.durationSeconds,
    required this.coordinates,
  });

  String get distanceLabel {
    if (distanceKm < 1) return '${(distanceKm * 1000).round()} м';
    return '${distanceKm.toStringAsFixed(1)} км';
  }

  String get durationLabel {
    final min = (durationSeconds / 60).round();
    if (min < 60) return '$min мин';
    final h = min ~/ 60;
    final m = min % 60;
    return m == 0 ? '$h ч' : '$h ч $m мин';
  }
}