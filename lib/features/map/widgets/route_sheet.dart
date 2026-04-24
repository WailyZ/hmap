import 'package:flutter/material.dart';
import '../../../data/models/route_result.dart';
import '../../../data/repositories/route_repository.dart';

class RouteSheet extends StatefulWidget {
  final double fromLat, fromLng, toLat, toLng;
  final void Function(String profile, RouteResult result) onConfirm;

  const RouteSheet({
    super.key,
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
    required this.onConfirm,
  });

  @override
  State<RouteSheet> createState() => _RouteSheetState();
}

class _RouteSheetState extends State<RouteSheet> {
  final _routeRepo = RouteRepository();
  Map<String, RouteResult?> _results = {};
  bool _loading = true;
  String _selected = 'driving';

  final _profiles = [
    ('driving', '🚗', 'Авто'),
    ('walking', '🚶', 'Пешком'),
    ('cycling', '🚴', 'Велосипед'),
    ('bus', '🚌', 'Автобус'),
  ];

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    final results = await _routeRepo.getAllProfiles(
      fromLat: widget.fromLat,
      fromLng: widget.fromLng,
      toLat: widget.toLat,
      toLng: widget.toLng,
    );
    if (mounted) setState(() {
      _results = results;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Маршрут', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            if (_loading)
              const CircularProgressIndicator()
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: _profiles.map((p) {
                  final profile = p.$1;
                  final emoji = p.$2;
                  final label = p.$3;
                  final result = _results[profile];
                  final isSelected = _selected == profile;
                  return GestureDetector(
                    onTap: result != null
                        ? () => setState(() => _selected = profile)
                        : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected
                            ? Border.all(
                          color:
                          Theme.of(context).colorScheme.primary,
                          width: 2,
                        )
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(emoji,
                              style: const TextStyle(fontSize: 28)),
                          const SizedBox(height: 4),
                          Text(label,
                              style: const TextStyle(fontSize: 12)),
                          if (result != null) ...[
                            Text(result.durationLabel,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected
                                        ? Theme.of(context)
                                        .colorScheme
                                        .primary
                                        : null,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : null)),
                            Text(result.distanceLabel,
                                style:
                                const TextStyle(fontSize: 10)),
                          ] else
                            const Text('—',
                                style: TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _results[_selected] != null
                      ? () => widget.onConfirm(
                      _selected, _results[_selected]!)
                      : null,
                  icon: const Icon(Icons.navigation),
                  label: const Text('Поехали!'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}