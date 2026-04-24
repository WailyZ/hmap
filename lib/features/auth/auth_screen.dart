  import 'package:flutter/material.dart';
  import 'package:firebase_auth/firebase_auth.dart';
  import 'package:google_sign_in/google_sign_in.dart';
  import '../../data/repositories/auth_repository.dart';
  import '../../data/repositories/user_repository.dart';

  class AuthScreen extends StatefulWidget {
    const AuthScreen({super.key});

    @override
    State<AuthScreen> createState() => _AuthScreenState();
  }

  class _AuthScreenState extends State<AuthScreen> {
    final _emailCtrl = TextEditingController();
    final _passCtrl = TextEditingController();
    final _nameCtrl = TextEditingController();
    final _authRepo = AuthRepository();
    final _userRepo = UserRepository();

    // Создаём инстанс GoogleSignIn правильно для новой версии
    final _googleSignIn = GoogleSignIn(scopes: ['email']);

    bool _isLogin = true;
    bool _loading = false;
    String? _error;

    @override
    void dispose() {
      _emailCtrl.dispose();
      _passCtrl.dispose();
      _nameCtrl.dispose();
      super.dispose();
    }

    Future<void> _submit() async {
      setState(() {
        _loading = true;
        _error = null;
      });
      try {
        if (_isLogin) {
          await _authRepo.signIn(_emailCtrl.text.trim(), _passCtrl.text);
        } else {
          if (_nameCtrl.text.trim().isEmpty) {
            setState(() => _error = 'Введите имя');
            return;
          }
          final cred = await _authRepo.register(
            _emailCtrl.text.trim(),
            _passCtrl.text,
          );
          await _userRepo.createUser(
            cred.user!.uid,
            _nameCtrl.text.trim(),
            _emailCtrl.text.trim(),
          );
        }
      } catch (e) {
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }

    Future<void> _signInGoogle() async {
      setState(() {
        _loading = true;
        _error = null;
      });
      try {
        // Для новой версии google_sign_in используем статический метод
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          // Пользователь отменил
          setState(() => _loading = false);
          return;
        }

        final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        final cred =
        await FirebaseAuth.instance.signInWithCredential(credential);

        // Создаём документ если первый вход
        final existing = await _userRepo.getUser(cred.user!.uid);
        if (existing == null) {
          await _userRepo.createUser(
            cred.user!.uid,
            cred.user!.displayName ?? 'Пользователь',
            cred.user!.email ?? '',
          );
          // Если у пользователя есть фото из Google — сохраняем
          if (cred.user!.photoURL != null) {
            await FirebaseAuth.instance.currentUser?.reload();
          }
        }
      } catch (e) {
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }

    Future<void> _signInAnon() async {
      setState(() {
        _loading = true;
        _error = null;
      });
      try {
        final cred = await FirebaseAuth.instance.signInAnonymously();
        final existing = await _userRepo.getUser(cred.user!.uid);
        if (existing == null) {
          await _userRepo.createUser(
            cred.user!.uid,
            'Гость',
            '',
          );
        }
      } catch (e) {
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.map_rounded, size: 72, color: Colors.blue),
                const SizedBox(height: 16),
                Text(
                  'MapFriends',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 32),
                if (!_isLogin) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Имя',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Пароль',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Text(_isLogin ? 'Войти' : 'Зарегистрироваться'),
                  ),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                    _isLogin = !_isLogin;
                    _error = null;
                  }),
                  child: Text(
                    _isLogin
                        ? 'Нет аккаунта? Зарегистрироваться'
                        : 'Уже есть аккаунт? Войти',
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('или'),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 12),
                // Google
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : _signInGoogle,
                    icon: const Text(
                      'G',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.red,
                      ),
                    ),
                    label: const Text('Войти через Google'),
                  ),
                ),
                const SizedBox(height: 8),
                // Анонимный
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : _signInAnon,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Войти как гость'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }