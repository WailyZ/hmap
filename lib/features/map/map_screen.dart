  import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as geolocator;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/models/place_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/friendship_repository.dart';
import '../../data/repositories/place_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../providers/theme_provider.dart';
import 'widgets/add_place_sheet.dart';
import 'widgets/route_sheet.dart';

class _AnnListener extends OnPointAnnotationClickListener {
  final void Function(PointAnnotation) onTap;
  _AnnListener({required this.onTap});

  @override
  bool onPointAnnotationClick(PointAnnotation annotation) {
    onTap(annotation);
    return true;
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  MapboxMap? _map;
  String? _loadedStyle;
  double _userLat = 42.87;
  double _userLng = 74.59;

  PointAnnotationManager? _placeManager;
  PointAnnotationManager? _friendManager;

  final _placeRepo = PlaceRepository();
  final _userRepo = UserRepository();
  final _friendRepo = FriendshipRepository();

  final Map<String, PlaceModel> _annotationToPlace = {};
  final Map<String, UserModel> _annotationToFriend = {};

  // Navigation
  bool _isNavigating = false;
  String _navDistance = '';
  String _navDuration = '';
  StreamSubscription<dynamic>? _navSub; // dynamic чтобы избежать конфликта типов

  // Current route layer
  bool _hasRoute = false;

  @override
  void dispose() {
    _navSub?.cancel();
    super.dispose();
  }

  Future<void> _requestLocation() async {
    bool serviceEnabled = await geolocator.Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    geolocator.LocationPermission permission =
    await geolocator.Geolocator.checkPermission();
    if (permission == geolocator.LocationPermission.denied) {
      permission = await geolocator.Geolocator.requestPermission();
    }
    if (permission == geolocator.LocationPermission.denied ||
        permission == geolocator.LocationPermission.deniedForever) return;

    final pos = await geolocator.Geolocator.getCurrentPosition(
      desiredAccuracy: geolocator.LocationAccuracy.high,
    );
    _userLat = pos.latitude;
    _userLng = pos.longitude;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await _userRepo.updateLocation(uid, _userLat, _userLng);
    }

    _map?.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(_userLng, _userLat)),
        zoom: 14,
      ),
      MapAnimationOptions(duration: 1000),
    );
  }

  void _onMapCreated(MapboxMap map) {
    _map = map;
    map.location.updateSettings(LocationComponentSettings(enabled: true));
    _requestLocation();
    _setupAnnotationManagers();
    _loadPlaces();
    _loadFriends();
  }

  Future<void> _setupAnnotationManagers() async {
    _placeManager = await _map!.annotations.createPointAnnotationManager();
    _friendManager = await _map!.annotations.createPointAnnotationManager();

    _placeManager!.addOnPointAnnotationClickListener(
      _AnnListener(onTap: _onPlaceTap),
    );
    _friendManager!.addOnPointAnnotationClickListener(
      _AnnListener(onTap: _onFriendTap),
    );
  }

  Future<Uint8List> _emojiToBytes(String emoji, {double size = 48}) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final tp = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(fontSize: size),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset.zero);
    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  Future<void> _loadPlaces() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final places = await _placeRepo.getVisiblePlaces(uid);
    await _placeManager?.deleteAll();
    _annotationToPlace.clear();

    for (final place in places) {
      final bytes = await _emojiToBytes(place.icon);
      final ann = await _placeManager?.create(
        PointAnnotationOptions(
          geometry: Point(coordinates: Position(place.lng, place.lat)),
          image: bytes,
          iconSize: 1.0,
        ),
      );
      if (ann != null) {
        _annotationToPlace[ann.id] = place;
      }
    }
  }

  Future<void> _loadFriends() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final friendUids = await _friendRepo.getFriendUids(uid);
    await _friendManager?.deleteAll();
    _annotationToFriend.clear();

    for (final fUid in friendUids) {
      final user = await _userRepo.getUser(fUid);
      if (user == null || user.lat == null || user.lng == null) continue;
      final bytes = await _emojiToBytes('👤');
      final ann = await _friendManager?.create(
        PointAnnotationOptions(
          geometry: Point(coordinates: Position(user.lng!, user.lat!)),
          image: bytes,
          iconSize: 1.0,
        ),
      );
      if (ann != null) {
        _annotationToFriend[ann.id] = user;
      }
    }
  }

  void _onPlaceTap(PointAnnotation ann) {
    final place = _annotationToPlace[ann.id];
    if (place == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PlaceCard(
        place: place,
        onRoute: () {
          Navigator.pop(context);
          _showRouteSheet(place.lat, place.lng);
        },
      ),
    );
  }

  void _onFriendTap(PointAnnotation ann) {
    final user = _annotationToFriend[ann.id];
    if (user == null) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundImage: user.photoUrl != null
                  ? NetworkImage(user.photoUrl!)
                  : null,
              child: user.photoUrl == null
                  ? Text(user.name.isNotEmpty ? user.name[0] : '?')
                  : null,
            ),
            const SizedBox(height: 12),
            Text(user.name, style: Theme.of(context).textTheme.titleLarge),
            Text(user.email, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  void _onMapTap(MapContentGestureContext ctx) {
    final lng = (ctx.point.coordinates.lng as num).toDouble();
    final lat = (ctx.point.coordinates.lat as num).toDouble();
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.directions),
              title: const Text('Построить маршрут'),
              onTap: () {
                Navigator.pop(context);
                _showRouteSheet(lat, lng);
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_location),
              title: const Text('Добавить место'),
              onTap: () {
                Navigator.pop(context);
                _showAddPlace(lat, lng);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onLongTap(MapContentGestureContext ctx) {
    final lng = (ctx.point.coordinates.lng as num).toDouble();
    final lat = (ctx.point.coordinates.lat as num).toDouble();
    _showAddPlace(lat, lng);
  }

  void _showRouteSheet(double lat, double lng) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => RouteSheet(
        fromLat: _userLat,
        fromLng: _userLng,
        toLat: lat,
        toLng: lng,
        onConfirm: (profile, result) {
          Navigator.pop(context);
          _drawRoute(result.coordinates);
          _startNavigation(lat, lng, result);
        },
      ),
    );
  }

  void _showAddPlace(double lat, double lng) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddPlaceSheet(
        lat: lat,
        lng: lng,
        onSaved: () {
          Navigator.pop(context);
          _loadPlaces();
        },
      ),
    );
  }

  Future<void> _drawRoute(List<List<double>> coords) async {
    if (_hasRoute) {
      try {
        await _map?.style.removeStyleLayer('route-layer');
        await _map?.style.removeStyleSource('route-source');
      } catch (_) {}
    }

    final geoJson = {
      'type': 'Feature',
      'geometry': {
        'type': 'LineString',
        'coordinates': coords,
      },
    };

    final themeProvider = context.read<ThemeProvider>();

    await _map?.style.addSource(GeoJsonSource(
      id: 'route-source',
      data: geoJson.toString(),
    ));

    await _map?.style.addLayer(LineLayer(
      id: 'route-layer',
      sourceId: 'route-source',
      lineColor: themeProvider.routeColor,
      lineWidth: 5.0,
      lineCap: LineCap.ROUND,
      lineJoin: LineJoin.ROUND,
    ));

    _hasRoute = true;
  }

  void _startNavigation(double toLat, double toLng, dynamic result) {
    setState(() {
      _isNavigating = true;
      _navDistance = result.distanceLabel;
      _navDuration = result.durationLabel;
    });

    // Используем geolocator.LocationSettings чтобы избежать конфликта с mapbox
    _navSub = geolocator.Geolocator.getPositionStream(
      locationSettings: const geolocator.LocationSettings(
        accuracy: geolocator.LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      _userLat = pos.latitude;
      _userLng = pos.longitude;
      _map?.flyTo(
        CameraOptions(
          center: Point(coordinates: Position(pos.longitude, pos.latitude)),
          zoom: 17.5,
          pitch: 50,
          bearing: pos.heading,
        ),
        MapAnimationOptions(duration: 500),
      );
    });
  }

  void _stopNavigation() {
    _navSub?.cancel();
    setState(() => _isNavigating = false);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final newStyle = themeProvider.mapStyle;
    if (_map != null && _loadedStyle != null && newStyle != _loadedStyle) {
      _loadedStyle = newStyle;
      _map!.loadStyleURI(newStyle);
    }

    return Scaffold(
      body: Stack(
        children: [
          MapWidget(
            styleUri: newStyle,
            onMapCreated: (map) {
              _loadedStyle = newStyle;
              _onMapCreated(map);
            },
            onTapListener: _onMapTap,
            onLongTapListener: _onLongTap,
          ),
          if (_isNavigating)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Навигация',
                                style: Theme.of(context).textTheme.titleSmall),
                            Text('$_navDistance • $_navDuration'),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _stopNavigation,
                        child: const Text('Стоп'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'my_pos',
                  onPressed: _requestLocation,
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'refresh',
                  onPressed: () {
                    _loadPlaces();
                    _loadFriends();
                  },
                  child: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final PlaceModel place;
  final VoidCallback onRoute;

  const _PlaceCard({required this.place, required this.onRoute});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text(place.icon, style: const TextStyle(fontSize: 48)),
          ),
          const SizedBox(height: 8),
          Text(
            place.name,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          if (place.photoUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                place.photoUrl!,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (place.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(place.description),
          ],
          if (place.pros.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Плюсы',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: Colors.green),
            ),
            Wrap(
              spacing: 8,
              children: place.pros
                  .map((p) => Chip(
                label: Text(p),
                backgroundColor: Colors.green.withOpacity(0.2),
              ))
                  .toList(),
            ),
          ],
          if (place.cons.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Минусы',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: Colors.red),
            ),
            Wrap(
              spacing: 8,
              children: place.cons
                  .map((c) => Chip(
                label: Text(c),
                backgroundColor: Colors.red.withOpacity(0.2),
              ))
                  .toList(),
            ),
          ],
          if (place.extraInfo.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Доп. информация',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(place.extraInfo),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRoute,
            icon: const Icon(Icons.directions),
            label: const Text('Построить маршрут'),
          ),
        ],
      ),
    );
  }
}