import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/env.dart';
import 'core/keyboard.dart';
import 'data/backend.dart';
import 'data/local_backend.dart';
import 'data/supabase_backend.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'features/shared/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Light/dark: follows the phone unless the user picked one in Profile.
  final theme = ThemeController();
  await theme.load();

  // Live backend when SUPABASE_URL/ANON_KEY are passed with --dart-define,
  // otherwise an in-memory demo backend with the same rules.
  final Backend backend = Env.hasSupabase ? SupabaseBackend() : LocalBackend();
  await backend.init();

  runApp(PartPulseApp(backend: backend, theme: theme));
}

class PartPulseApp extends StatefulWidget {
  final Backend backend;
  final ThemeController theme;
  const PartPulseApp({super.key, required this.backend, required this.theme});

  @override
  State<PartPulseApp> createState() => _PartPulseAppState();
}

class _PartPulseAppState extends State<PartPulseApp> {
  @override
  void initState() {
    super.initState();
    widget.theme.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    widget.theme.removeListener(_onThemeChanged);
    super.dispose();
  }

  /// Screens read colours from [AppColors] directly, so after a light/dark
  /// switch every element (including screens under the current one and open
  /// sheets) is rebuilt to pick up the new palette.
  void _onThemeChanged() {
    setState(() {});
    void markAll(Element e) {
      e.markNeedsBuild();
      e.visitChildren(markAll);
    }

    (context as Element).visitChildren(markAll);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>.value(value: widget.theme),
        ChangeNotifierProvider(create: (_) => AppState(widget.backend)),
      ],
      child: MaterialApp(
        title: 'PartPulse',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: widget.theme.mode,
        navigatorObservers: [KeyboardDismissObserver()],
        builder: (context, child) => TapOutsideToDismiss(child: child ?? const SizedBox.shrink()),
        home: const SplashScreen(),
      ),
    );
  }
}
