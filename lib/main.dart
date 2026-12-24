import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/setup_screen.dart';
import 'state/app_state.dart';
import 'state/settings.dart';
import 'theme.dart';
import 'widgets/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.isConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }
  final settings = AppSettings();
  await settings.load();
  runApp(ZamGigsApp(settings: settings));
}

class ZamGigsApp extends StatelessWidget {
  const ZamGigsApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return SettingsScope(
          settings: settings,
          child: MaterialApp(
            title: 'ZamGigs',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(),
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(textScaler: TextScaler.linear(settings.textScale)),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AppConfig.isConfigured ? const AuthGate() : const SetupScreen(),
          ),
        );
      },
    );
  }
}

/// Shows the auth screen when signed out, and the app shell when signed in.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = Supabase.instance.client.auth;
  Session? _session;
  AppState? _appState;

  @override
  void initState() {
    super.initState();
    _session = _auth.currentSession;
    _syncState();
    _auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      final next = data.session;
      if (next?.user.id != _session?.user.id) {
        _appState?.dispose();
        _appState = null;
        _session = next;
        _syncState();
      } else {
        _session = next;
      }
      setState(() {});
    });
  }

  void _syncState() {
    if (_session != null && _appState == null) {
      final state = AppState(Supabase.instance.client, _session!);
      _appState = state;
      state.load();
    }
  }

  @override
  void dispose() {
    _appState?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) return const AuthScreen();

    final state = _appState;
    if (state == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        if (state.loading && state.profile == null) {
          return const _LoadingSplash();
        }
        if (state.profile == null) {
          return _ProfileError(message: state.error ?? 'Could not load your profile.', onRetry: state.load);
        }
        return HomeShell(state: state);
      },
    );
  }
}

class _LoadingSplash extends StatelessWidget {
  const _LoadingSplash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandWordmark(size: 30),
            const SizedBox(height: 24),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.red),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandWordmark(size: 28),
                const SizedBox(height: 28),
                const Icon(Icons.cloud_off_rounded, size: 44, color: AppColors.textTertiary),
                const SizedBox(height: 14),
                const Text('We could not load your account', style: AppText.h2, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text(message, style: AppText.bodyMuted, textAlign: TextAlign.center),
                const SizedBox(height: 22),
                AppButton(label: 'Try again', onPressed: onRetry, icon: Icons.refresh_rounded, expand: false),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Sign out',
                  kind: AppButtonKind.ghost,
                  expand: false,
                  onPressed: () => Supabase.instance.client.auth.signOut(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
