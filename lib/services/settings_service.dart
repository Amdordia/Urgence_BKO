import 'package:shared_preferences/shared_preferences.dart';

/// Service Singleton pour centraliser tous les réglages utilisateur
class SettingsService {
  SettingsService._privateConstructor();
  static final SettingsService instance = SettingsService._privateConstructor();

  static const String _keySearchRadius = 'search_radius_km';
  static const String _keyOfflineMode = 'offline_mode';

  double _searchRadiusKm = 10.0; // Défaut : 10 km
  bool _offlineMode = false;

  double get searchRadiusKm => _searchRadiusKm;
  bool get offlineMode => _offlineMode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _searchRadiusKm = prefs.getDouble(_keySearchRadius) ?? 10.0;
    _offlineMode = prefs.getBool(_keyOfflineMode) ?? false;
  }

  Future<void> setSearchRadius(double km) async {
    _searchRadiusKm = km;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keySearchRadius, km);
  }

  Future<void> setOfflineMode(bool value) async {
    _offlineMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOfflineMode, value);
  }
}
