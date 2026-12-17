import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_shell_screen.dart';
import 'screens/profile_selector_screen.dart';
import 'state/app_state.dart';
import 'theme/acinema_theme.dart';
import 'widgets/media_artwork.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (FlutterErrorDetails details) =>
      const _FriendlyErrorView();
  runApp(const ACinemaApp());
}

/// Shown in place of the red error screen when a part of the UI fails.
class _FriendlyErrorView extends StatelessWidget {
  const _FriendlyErrorView();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0B0B12),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.error_outline_rounded,
                color: Color(0xFFFF6B81),
                size: 48,
              ),
              SizedBox(height: 14),
              Text(
                'Something went wrong on this screen.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Go back and try again. If it keeps happening, restart the app.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFB3B4CC), fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ACinemaApp extends StatefulWidget {
  const ACinemaApp({super.key, this.initialState});

  final AppState? initialState;

  @override
  State<ACinemaApp> createState() => _ACinemaAppState();
}

class _ACinemaAppState extends State<ACinemaApp> {
  late final AppState _appState;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.initialState == null;
    _appState = widget.initialState ?? AppState();
    if (!_appState.isInitialized) {
      _appState.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsState) {
      _appState.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.select):
            const ActivateIntent(),
      },
      child: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          return MaterialApp(
            title: 'ACinema',
            debugShowCheckedModeBanner: false,
            theme: ACinemaTheme.lightTheme(),
            darkTheme: ACinemaTheme.darkTheme(),
            themeMode: _appState.themeMode,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final scale = _appState.largeTextMode ? 1.18 : 1.04;
              return MediaQuery(
                data: media.copyWith(textScaler: TextScaler.linear(scale)),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: _buildHome(),
          );
        },
      ),
    );
  }

  Widget _buildHome() {
    if (!_appState.isInitialized) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ACinemaBrandLogo(fontSize: 38),
              SizedBox(height: 24),
              CircularProgressIndicator(color: ACinemaColors.primary),
            ],
          ),
        ),
      );
    }

    if (_appState.activeProfile == null) {
      return ProfileSelectorScreen(appState: _appState);
    }

    return HomeShellScreen(appState: _appState);
  }
}
