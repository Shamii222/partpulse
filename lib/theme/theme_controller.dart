import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Decides light vs dark for the whole app.
///  * System (default): follows the phone's dark-mode setting, live.
///  * Light / Dark: user override from Profile > Appearance (saved on device).
/// When the result changes it updates [AppColors.isDark], the status/navigation
/// bar icons, and notifies the app root, which rebuilds every screen.
class ThemeController extends ChangeNotifier with WidgetsBindingObserver {
  static const _prefKey = 'theme_mode';

  ThemeMode mode = ThemeMode.system;

  bool get isDark =>
      mode == ThemeMode.dark ||
      (mode == ThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      mode = ThemeMode.values.firstWhere((m) => m.name == saved, orElse: () => ThemeMode.system);
    } catch (_) {
      mode = ThemeMode.system;
    }
    WidgetsBinding.instance.addObserver(this);
    _apply();
  }

  Future<void> setMode(ThemeMode m) async {
    if (m == mode) return;
    mode = m;
    _apply();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, m.name);
    } catch (_) {/* not saved; still applied for this session */}
  }

  /// Called by Flutter when the phone switches between light and dark.
  @override
  void didChangePlatformBrightness() {
    if (mode != ThemeMode.system) return;
    _apply();
    notifyListeners();
  }

  void _apply() {
    final dark = isDark;
    AppColors.isDark = dark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: AppColors.bg,
      systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    ));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
