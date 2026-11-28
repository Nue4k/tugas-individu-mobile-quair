import 'package:shared_preferences/shared_preferences.dart';

class CityStorageService {
  static const String lastCityKey = 'last_searched_city';
  static const String historyKey = 'search_history';
  static const String defaultCity = 'Jakarta';
  static const int maxHistoryItems = 8;

  Future<String> getLastCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(lastCityKey)?.trim();
    if (saved == null || saved.isEmpty) {
      return defaultCity;
    }
    return saved;
  }

  Future<List<String>> getSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(historyKey) ?? <String>[];
  }

  Future<List<String>> saveCity(String city) async {
    final trimmed = city.trim();
    if (trimmed.isEmpty) {
      return getSearchHistory();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(lastCityKey, trimmed);

    final existing = prefs.getStringList(historyKey) ?? <String>[];
    final updated = <String>[
      trimmed,
      ...existing.where(
        (item) => item.toLowerCase() != trimmed.toLowerCase(),
      ),
    ];

    if (updated.length > maxHistoryItems) {
      updated.removeRange(maxHistoryItems, updated.length);
    }

    await prefs.setStringList(historyKey, updated);
    return updated;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(historyKey);
  }
}
