import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_schema.g.dart';

const _accentColor = Color(0xFF3ECF8E);
const _errorColor = Color(0xFFD32F2F);
const _textColor = Color(0xFF1C1C1C);

Future<void> main() async {
  await Supabase.initialize(
    url: 'SUPABASE_URL',
    publishableKey: 'SUPABASE_PUBLISHABLE_KEY',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'Supabase Flutter Demo',
      color: _accentColor,
      textStyle: const TextStyle(color: _textColor, fontSize: 16),
      builder: (context, child) => const MyWidget(),
    );
  }
}

class MyWidget extends StatefulWidget {
  const MyWidget({super.key});

  @override
  State<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<MyWidget> {
  User? _user;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _user = Supabase.instance.client.auth.currentUser;
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        setState(() {
          _user = data.session?.user;
        });
      },
      onError: (error, stackTrace) {
        // Network errors (e.g. offline) are emitted as stream errors.
        // Handle or log them here; omitting this handler causes an unhandled
        // exception when the device has no connectivity.
      },
    );
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ColoredBox(
              color: _accentColor,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Profile Example',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            Expanded(
              child: _user == null ? const _LoginForm() : const _ProfileForm(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  bool _loading = false;
  String? _error;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Login failed';
        });
      }
    }
  }

  Future<void> _signUp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signUp(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Signup failed';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return _loading
        ? const Center(child: Text('Loading'))
        : ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            children: [
              _TextInput(
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
              ),
              const SizedBox(height: 16),
              _TextInput(
                label: 'Password',
                obscureText: true,
                controller: _passwordController,
              ),
              const SizedBox(height: 16),
              _Button(
                label: 'Login',
                onPressed: () => unawaited(_signIn()),
              ),
              const SizedBox(height: 16),
              _Button(
                label: 'Signup',
                onPressed: () => unawaited(_signUp()),
              ),
              if (error != null) _Message(error, isError: true),
            ],
          );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm();

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  var _loading = true;
  String? _message;
  var _messageIsError = false;
  final _usernameController = TextEditingController();
  final _websiteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfile());
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageIsError = isError;
    });
  }

  Future<void> _loadProfile() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      final profile = await Supabase.instance.client
          .table(Profiles.table)
          .select()
          .where(Profiles.id.eq(userId))
          .maybeSingle();
      if (profile != null && mounted) {
        setState(() {
          _usernameController.text = profile.username ?? '';
          _websiteController.text = profile.website ?? '';
        });
      }
    } catch (_) {
      _showMessage('Error occurred while getting profile', isError: true);
    }
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException {
      _showMessage(
        'Signed out, but the session was not revoked',
        isError: true,
      );
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client
          .table(Profiles.table)
          .upsert(
            ProfilesInsert(
              id: userId,
              username: _usernameController.text,
              website: _websiteController.text,
              updatedAt: DateTime.now(),
            ),
          );
      _showMessage('Saved profile');
    } catch (_) {
      _showMessage('Error saving profile', isError: true);
    }
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    return _loading
        ? const Center(child: Text('Loading'))
        : ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            children: [
              _TextInput(label: 'Username', controller: _usernameController),
              const SizedBox(height: 16),
              _TextInput(label: 'Website', controller: _websiteController),
              const SizedBox(height: 16),
              _Button(
                label: 'Save',
                onPressed: () => unawaited(_saveProfile()),
              ),
              const SizedBox(height: 16),
              _Button(
                label: 'Sign Out',
                onPressed: () => unawaited(_signOut()),
              ),
              if (message != null) _Message(message, isError: _messageIsError),
            ],
          );
  }
}

class _TextInput extends StatefulWidget {
  const _TextInput({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  State<_TextInput> createState() => _TextInputState();
}

class _TextInputState extends State<_TextInput> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(widget.label),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF9E9E9E)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: EditableText(
              controller: widget.controller,
              focusNode: _focusNode,
              keyboardType: widget.keyboardType,
              obscureText: widget.obscureText,
              style: const TextStyle(color: _textColor, fontSize: 16),
              cursorColor: _accentColor,
              backgroundCursorColor: const Color(0xFF9E9E9E),
            ),
          ),
        ),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _accentColor,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(label, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        message,
        style: TextStyle(color: isError ? _errorColor : _textColor),
      ),
    );
  }
}
