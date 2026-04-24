import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants.dart';
import '../../../data/models/place_model.dart';
import '../../../data/repositories/friendship_repository.dart';
import '../../../data/repositories/place_repository.dart';

class AddPlaceSheet extends StatefulWidget {
  final double lat, lng;
  final VoidCallback onSaved;

  const AddPlaceSheet({
    super.key,
    required this.lat,
    required this.lng,
    required this.onSaved,
  });

  @override
  State<AddPlaceSheet> createState() => _AddPlaceSheetState();
}

class _AddPlaceSheetState extends State<AddPlaceSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _extraCtrl = TextEditingController();
  final _proCtrl = TextEditingController();
  final _conCtrl = TextEditingController();

  String _selectedIcon = AppConstants.placeIcons.first;
  File? _photo;
  final List<String> _pros = [];
  final List<String> _cons = [];
  bool _saving = false;

  final _placeRepo = PlaceRepository();
  final _friendRepo = FriendshipRepository();

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(source: ImageSource.gallery);
    if (xFile != null) setState(() => _photo = File(xFile.path));
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      String? photoUrl;

      final tempPlace = PlaceModel(
        id: '',
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        lat: widget.lat,
        lng: widget.lng,
        createdBy: uid,
        icon: _selectedIcon,
        photoUrl: null,
        pros: _pros,
        cons: _cons,
        extraInfo: _extraCtrl.text.trim(),
        createdAt: DateTime.now(),
      );

      if (_photo != null) {
        photoUrl = await _placeRepo.uploadPlacePhoto(
            '${uid}_${DateTime.now().millisecondsSinceEpoch}', _photo!);
      }

      final place = PlaceModel(
        id: '',
        name: tempPlace.name,
        description: tempPlace.description,
        lat: tempPlace.lat,
        lng: tempPlace.lng,
        createdBy: uid,
        icon: _selectedIcon,
        photoUrl: photoUrl,
        pros: _pros,
        cons: _cons,
        extraInfo: _extraCtrl.text.trim(),
        createdAt: DateTime.now(),
      );

      final friendUids = await _friendRepo.getFriendUids(uid);
      await _placeRepo.addPlace(
        place: place,
        visibleToUids: [uid, ...friendUids],
      );
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text('Добавить место',
                style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 16),
          // Icon selector
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AppConstants.placeIcons.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final icon = AppConstants.placeIcons[i];
                return GestureDetector(
                  onTap: () => setState(() => _selectedIcon = icon),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _selectedIcon == icon
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                      border: _selectedIcon == icon
                          ? Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2)
                          : null,
                    ),
                    child: Center(
                      child:
                      Text(icon, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Название *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          // Photo
          GestureDetector(
            onTap: _pickPhoto,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              child: _photo != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_photo!, fit: BoxFit.cover,
                    width: double.infinity),
              )
                  : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo, size: 32),
                  SizedBox(height: 8),
                  Text('Добавить фото'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Описание',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          // Pros
          Text('Плюсы',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: Colors.green)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _proCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Добавить плюс...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () {
                  final v = _proCtrl.text.trim();
                  if (v.isNotEmpty) {
                    setState(() {
                      _pros.add(v);
                      _proCtrl.clear();
                    });
                  }
                },
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: _pros
                .map((p) => Chip(
              label: Text(p),
              backgroundColor: Colors.green.withOpacity(0.2),
              onDeleted: () => setState(() => _pros.remove(p)),
            ))
                .toList(),
          ),
          const SizedBox(height: 8),
          // Cons
          Text('Минусы',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: Colors.red)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _conCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Добавить минус...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () {
                  final v = _conCtrl.text.trim();
                  if (v.isNotEmpty) {
                    setState(() {
                      _cons.add(v);
                      _conCtrl.clear();
                    });
                  }
                },
                icon: const Icon(Icons.add),
                style: IconButton.styleFrom(
                    backgroundColor: Colors.red),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: _cons
                .map((c) => Chip(
              label: Text(c),
              backgroundColor: Colors.red.withOpacity(0.2),
              onDeleted: () => setState(() => _cons.remove(c)),
            ))
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _extraCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Дополнительная информация',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                height: 20,
                width: 20,
                child:
                CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
                  : const Text('Сохранить'),
            ),
          ),
        ],
      ),
    );
  }
}