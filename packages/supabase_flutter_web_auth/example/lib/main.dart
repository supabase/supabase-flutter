import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:supabase_flutter_web_auth/supabase_flutter_web_auth.dart';

const _accentColor = Color(0xFF3ECF8E);
const _textColor = Color(0xFF1C1C1C);

Future<void> main() async {
  await Supabase.initialize(
    url: 'SUPABASE_URL',
    publishableKey: 'SUPABASE_PUBLISHABLE_KEY',
    authOptions: const FlutterAuthClientOptions(
      oauthLauncher: FlutterWebAuth2OAuthLauncher(),
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'supabase_flutter_web_auth Demo',
      color: _accentColor,
      textStyle: const TextStyle(color: _textColor, fontSize: 16),
      builder: (context, child) => const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  User? _user;
  String? _message;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _user = Supabase.instance.client.auth.currentUser;
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        final user = data.session?.user;
        setState(() {
          if (user?.id != _user?.id) _message = null;
          _user = user;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        _showMessage('Authentication error: $error');
      },
    );
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }

  void _showMessage(String? message) {
    if (!mounted) return;
    setState(() {
      _message = message;
    });
  }

  Future<void> _signInWithGitHub() async {
    _showMessage(null);
    try {
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: kIsWeb
            ? null
            : 'io.supabase.flutterwebauthexample://oauth-callback',
      );
      if (!launched) _showMessage('Sign-in was cancelled');
    } on Object catch (error) {
      _showMessage('Could not start sign-in: $error');
    }
  }

  Future<void> _signOut() async {
    _showMessage(null);
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException catch (error) {
      _showMessage('Signed out, but not on the server: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final message = _message;
    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              const Text(
                'OAuth via web auth session',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              if (user == null)
                _Button(
                  label: 'Sign in with GitHub',
                  onPressed: () => unawaited(_signInWithGitHub()),
                )
              else ...[
                Text('Signed in as ${user.email}'),
                _Button(
                  label: 'Sign out',
                  onPressed: () => unawaited(_signOut()),
                ),
              ],
              if (message != null) Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _Button extends StatefulWidget {
  const _Button({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  var _focused = false;

  void _activate(ActivateIntent intent) => widget.onPressed();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: _activate,
          ),
        },
        child: GestureDetector(
          onTap: widget.onPressed,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _accentColor,
              border: Border.all(
                color: _focused ? _textColor : _accentColor,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(widget.label),
            ),
          ),
        ),
      ),
    );
  }
}
