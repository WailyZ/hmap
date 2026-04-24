import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/models/friendship_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/friendship_repository.dart';
import '../../data/repositories/user_repository.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _userRepo = UserRepository();
  final _friendRepo = FriendshipRepository();
  final _searchCtrl = TextEditingController();
  bool _searching = false;
  int _reloadKey = 0;

  Future<void> _search() async {
    final email = _searchCtrl.text.trim();
    if (email.isEmpty) return;
    setState(() => _searching = true);
    final user = await _userRepo.getUserByEmail(email);
    setState(() => _searching = false);

    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Пользователь не найден')),
        );
      }
      return;
    }

    final myUid = FirebaseAuth.instance.currentUser!.uid;
    if (user.uid == myUid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Это вы!')),
        );
      }
      return;
    }

    if (mounted) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('Добавить ${user.name}?'),
          content: Text('Отправить заявку в друзья для ${user.email}?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Отмена')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Отправить')),
          ],
        ),
      );
      if (ok == true) {
        await _friendRepo.sendRequest(myUid, user.uid);
        _searchCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Заявка отправлена')),
        );
      }
    }
  }

  void _reload() => setState(() => _reloadKey++);

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Друзья')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'Поиск по email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                _searching
                    ? const CircularProgressIndicator()
                    : IconButton.filled(
                  onPressed: _search,
                  icon: const Icon(Icons.person_add),
                ),
              ],
            ),
          ),
          // Incoming requests
          StreamBuilder<List<FriendshipModel>>(
            key: ValueKey(_reloadKey),
            stream: _friendRepo.incomingRequests(myUid),
            builder: (context, snap) {
              final requests = snap.data ?? [];
              if (requests.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Входящие заявки',
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  ...requests.map((r) => FutureBuilder<UserModel?>(
                    future: _userRepo.getUser(r.user1),
                    builder: (context, userSnap) {
                      final user = userSnap.data;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: user?.photoUrl != null
                              ? NetworkImage(user!.photoUrl!)
                              : null,
                          child: user?.photoUrl == null
                              ? Text(user?.name.isNotEmpty == true
                              ? user!.name[0]
                              : '?')
                              : null,
                        ),
                        title: Text(user?.name ?? '...'),
                        subtitle: Text(user?.email ?? ''),
                        trailing: FilledButton(
                          onPressed: () async {
                            await _friendRepo.acceptRequest(r.id);
                            _reload();
                          },
                          child: const Text('Принять'),
                        ),
                      );
                    },
                  )),
                  const Divider(),
                ],
              );
            },
          ),
          // Friends list
          Expanded(
            child: FutureBuilder<List<String>>(
              key: ValueKey(_reloadKey),
              future: _friendRepo.getFriendUids(myUid),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final uids = snap.data ?? [];
                if (uids.isEmpty) {
                  return const Center(child: Text('Нет друзей'));
                }
                return ListView.builder(
                  itemCount: uids.length,
                  itemBuilder: (_, i) {
                    return FutureBuilder<UserModel?>(
                      future: _userRepo.getUser(uids[i]),
                      builder: (context, userSnap) {
                        final user = userSnap.data;
                        if (user == null) return const SizedBox.shrink();
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: user.photoUrl != null
                                ? NetworkImage(user.photoUrl!)
                                : null,
                            child: user.photoUrl == null
                                ? Text(user.name.isNotEmpty
                                ? user.name[0]
                                : '?')
                                : null,
                          ),
                          title: Text(user.name),
                          subtitle: Text(user.email),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}