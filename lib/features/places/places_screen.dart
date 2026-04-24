import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/models/place_model.dart';
import '../../data/repositories/place_repository.dart';

class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final _placeRepo = PlaceRepository();
  late Future<List<PlaceModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    setState(() => _future = _placeRepo.getMyPlaces(uid));
  }

  Future<void> _delete(PlaceModel place) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить место?'),
        content: Text('«${place.name}» будет удалено.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Удалить')),
        ],
      ),
    );
    if (ok == true) {
      await _placeRepo.deletePlace(place.id);
      _load();
    }
  }

  void _showDetail(PlaceModel place) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(16),
          children: [
            Center(
                child: Text(place.icon,
                    style: const TextStyle(fontSize: 48))),
            const SizedBox(height: 8),
            Text(place.name,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center),
            if (place.photoUrl != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(place.photoUrl!,
                    height: 200, fit: BoxFit.cover),
              ),
            ],
            if (place.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(place.description),
            ],
            if (place.pros.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Плюсы',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: Colors.green)),
              Wrap(
                  spacing: 8,
                  children: place.pros
                      .map((p) => Chip(
                    label: Text(p),
                    backgroundColor:
                    Colors.green.withOpacity(0.2),
                  ))
                      .toList()),
            ],
            if (place.cons.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Минусы',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: Colors.red)),
              Wrap(
                  spacing: 8,
                  children: place.cons
                      .map((c) => Chip(
                    label: Text(c),
                    backgroundColor:
                    Colors.red.withOpacity(0.2),
                  ))
                      .toList()),
            ],
            if (place.extraInfo.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Доп. информация',
                  style: Theme.of(context).textTheme.titleSmall),
              Text(place.extraInfo),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мои места')),
      body: FutureBuilder<List<PlaceModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Ошибка: ${snap.error}'));
          }
          final places = snap.data ?? [];
          if (places.isEmpty) {
            return const Center(child: Text('Нет мест'));
          }
          return ListView.builder(
            itemCount: places.length,
            itemBuilder: (_, i) {
              final place = places[i];
              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: Text(place.icon,
                      style: const TextStyle(fontSize: 28)),
                  title: Text(place.name),
                  subtitle: place.description.isNotEmpty
                      ? Text(place.description,
                      maxLines: 1, overflow: TextOverflow.ellipsis)
                      : null,
                  onTap: () => _showDetail(place),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'delete') _delete(place);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Удалить'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}