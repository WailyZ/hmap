import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isDark = false;

  bool get isDark => _isDark;

  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  String get mapStyle =>
      _isDark ? MapboxStyles.DARK : MapboxStyles.STANDARD;

  int get routeColor => _isDark
      ? const Color(0xFF60AFFF).value
      : const Color(0xFF1A6BFF).value;

  String get mapStyleLabel => _isDark ? 'Dark' : 'Light';

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
  }
}