import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'route_service.dart';

class LocationService {
  LocationService._privateConstructor();
  static final LocationService instance = LocationService._privateConstructor();

  Future<bool> handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return false;
    }
    return true;
  }

  Future<Position?> getCurrentPosition() async {
    final hasPermission = await handleLocationPermission();
    if (!hasPermission) return null;
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
    } catch (e) {
      print('Erreur ou timeout lors de la récupération GPS: $e');
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    var p = 0.017453292519943295;
    var c = cos;
    var a = 0.5 -
        c((lat2 - lat1) * p) / 2 +
        c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  /// Retourne un objet structuré avec la distance (km) et potentiellement l'ETA (minutes)
  /// { 'distance': 2.5, 'duration': 8, 'mode': 'ors' | 'haversine' }
  Future<Map<String, dynamic>> getSmartDistanceAndEta(double startLat, double startLng, double endLat, double endLng) async {
    // 1. Calcul de base hors-ligne (rapide et synchrone)
    final double haversineDist = calculateDistance(startLat, startLng, endLat, endLng);
    final fallbackResult = {
      'distance': haversineDist,
      'duration': null,
      'mode': 'haversine',
    };

    // 2. Vérification réseau
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      return fallbackResult;
    }

    // 3. Appel API ORS si en ligne
    final routeData = await RouteService.instance.getDrivingEta(startLat, startLng, endLat, endLng);
    
    if (routeData != null) {
      return {
        'distance': routeData['distance'],
        'duration': routeData['duration'],
        'mode': 'ors',
      };
    }

    // 4. Fallback si l'API échoue
    return fallbackResult;
  }
}
