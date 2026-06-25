import '../data/local/local_database.dart';

class ThemeService {
  final LocalDatabase _localDatabase;

  ThemeService({required LocalDatabase localDatabase})
      : _localDatabase = localDatabase;

  static const _themeKey = 'app_theme_mode';
  static const _darkModeValue = 'dark';
  static const _lightModeValue = 'light';

  /// Get the current theme mode preference
  Future<bool> isDarkModeEnabled() async {
    final savedTheme = await _localDatabase.getMeta(_themeKey);
    return savedTheme == _darkModeValue;
  }

  /// Set theme mode preference
  Future<void> setDarkMode(bool isDark) async {
    final value = isDark ? _darkModeValue : _lightModeValue;
    await _localDatabase.setMeta(_themeKey, value);
  }

  /// Toggle theme mode
  Future<bool> toggleTheme() async {
    final isDark = await isDarkModeEnabled();
    await setDarkMode(!isDark);
    return !isDark;
  }
}
