import '../data/local/local_database.dart';

class LocalizationService {
  final LocalDatabase _localDatabase;

  LocalizationService({required LocalDatabase localDatabase})
      : _localDatabase = localDatabase;

  static const _languageKey = 'app_language';
  static const _defaultLanguage = 'es';

  /// Get current language code
  Future<String> getCurrentLanguage() async {
    final saved = await _localDatabase.getMeta(_languageKey);
    return saved ?? _defaultLanguage;
  }

  /// Set language and save preference
  Future<void> setLanguage(String languageCode) async {
    if (!['es', 'en', 'pt'].contains(languageCode)) {
      throw ArgumentError('Unsupported language: $languageCode');
    }
    await _localDatabase.setMeta(_languageKey, languageCode);
  }

  /// Get list of available languages
  List<LanguageOption> getAvailableLanguages() {
    return [
      LanguageOption(code: 'es', name: 'Español'),
      LanguageOption(code: 'en', name: 'English'),
      LanguageOption(code: 'pt', name: 'Português'),
    ];
  }
}

class LanguageOption {
  final String code;
  final String name;

  LanguageOption({required this.code, required this.name});
}
