import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _userRepo = UserRepository();
  final _authRepo = AuthRepository();
  UserModel? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final user = await _userRepo.getUser(uid);
    if (mounted) setState(() {
      _user = user;
      _loading = false;
    });
  }

  Future<void> _changeAvatar() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(source: ImageSource.gallery);
    if (xFile == null) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final url = await _userRepo.uploadAvatar(uid, File(xFile.path));
    if (mounted) setState(() => _user = _user?.copyWith(photoUrl: url));
  }

  Future<void> _editName() async {
    final ctrl = TextEditingController(text: _user?.name);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Изменить имя'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('Сохранить')),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      await _userRepo.updateName(uid, result);
      if (mounted) setState(() => _user = _user?.copyWith(name: result));
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Выйти?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Выйти')),
        ],
      ),
    );
    if (ok == true) await _authRepo.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = _user;
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 56,
                  backgroundImage: user?.photoUrl != null
                      ? NetworkImage(user!.photoUrl!)
                      : null,
                  child: user?.photoUrl == null
                      ? Text(
                    user?.name.isNotEmpty == true ? user!.name[0] : '?',
                    style: const TextStyle(fontSize: 40),
                  )
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: IconButton.filled(
                    onPressed: _changeAvatar,
                    icon: const Icon(Icons.edit, size: 18),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            title: Text(user?.name ?? ''),
            subtitle: const Text('Имя'),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _editName,
            ),
          ),
          ListTile(
            title: Text(user?.email ?? ''),
            subtitle: const Text('Email'),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Тёмная тема'),
            subtitle: Text('Стиль карты: ${themeProvider.mapStyleLabel}'),
            value: themeProvider.isDark,
            onChanged: (_) => themeProvider.toggle(),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('О приложении'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'MapFriends',
              applicationVersion: '1.0.0',
              applicationLegalese: '© 2024 MapFriends',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Выйти', style: TextStyle(color: Colors.red)),
            onTap: _signOut,
          ),
        ],
      ),
    );
  }
}