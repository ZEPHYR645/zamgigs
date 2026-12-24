import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings the user can change on the Settings page.
/// They are saved on the device and shared by the web and Android builds.
class AppSettings extends ChangeNotifier {
  static const double minTextScale = 0.9;
  static const double maxTextScale = 1.3;
  static const List<String> startTabs = ['Feed', 'Search', 'Messages'];

  double textScale = 1.0;
  bool compactFeed = false;
  String startTab = 'Feed';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      textScale = (prefs.getDouble('text_scale') ?? 1.0).clamp(minTextScale, maxTextScale);
      compactFeed = prefs.getBool('compact_feed') ?? false;
      final tab = prefs.getString('start_tab') ?? 'Feed';
      startTab = startTabs.contains(tab) ? tab : 'Feed';
    } catch (_) {
      // Keep the defaults when device storage is not ready.
    }
    notifyListeners();
  }

  Future<void> setTextScale(double value) async {
    textScale = value.clamp(minTextScale, maxTextScale);
    notifyListeners();
    await _save((p) => p.setDouble('text_scale', textScale));
  }

  Future<void> setCompactFeed(bool value) async {
    compactFeed = value;
    notifyListeners();
    await _save((p) => p.setBool('compact_feed', compactFeed));
  }

  Future<void> setStartTab(String value) async {
    if (!startTabs.contains(value)) return;
    startTab = value;
    notifyListeners();
    await _save((p) => p.setString('start_tab', startTab));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences prefs) write) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await write(prefs);
    } catch (_) {
      // The setting still works for this session.
    }
  }
}

/// Lets any screen read the live settings and rebuild when they change.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope({super.key, required AppSettings settings, required super.child})
      : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    return scope!.notifier!;
  }

  /// Reads the settings in a callback without making the caller rebuild.
  static AppSettings read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<SettingsScope>();
    return scope!.notifier!;
  }
}
