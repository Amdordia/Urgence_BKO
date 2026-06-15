import 'package:dio/dio.dart';
import '../core/secrets.dart';

class RouteService {
  // Toujours un Singleton. Quand je gère des requêtes HTTP, je veux réutiliser
  // le même client Dio pour optimiser les connexions TCP.
  RouteService._privateConstructor();
  static final RouteService instance = RouteService._privateConstructor();

  // J'utilise Dio car il gère très bien les timeouts. Ici, si l'API met plus
  // de 5 secondes à répondre (ex: mauvaise connexion 3G), je coupe direct pour
  // basculer sur le calcul Haversine (vol d'oiseau) local.
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://api.openrouteservice.org',
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
  ));

  /// Retourne { 'distance': double (km), 'duration': int (minutes) } ou null
  Future<Map<String, dynamic>?> getDrivingEta(double startLat, double startLng, double endLat, double endLng) async {
    try {
      // Sécurité : si on a oublié de mettre la clé, je ne fais même pas la requête.
      if (Secrets.orsApiKey == 'METS_TA_CLE_ORS_ICI') {
        return null;
      }

      // J'attaque le endpoint routing voiture.
      final response = await _dio.get(
        '/v2/directions/driving-car',
        queryParameters: {
          'api_key': Secrets.orsApiKey,
          // Piège classique en cartographie : OpenRouteService (comme GeoJSON)
          // utilise le format [longitude, latitude], contrairement à Google Maps !
          'start': '$startLng,$startLat',
          'end': '$endLng,$endLat',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        // Je parcours l'arbre JSON (features -> properties -> summary)
        final features = response.data['features'] as List?;
        if (features != null && features.isNotEmpty) {
          final properties = features.first['properties'] as Map<String, dynamic>?;
          if (properties != null) {
            final summary = properties['summary'] as Map<String, dynamic>?;
            if (summary != null) {
              final double distanceMeters = (summary['distance'] as num).toDouble();
              final double durationSeconds = (summary['duration'] as num).toDouble();
              
              // L'API me répond en mètres et secondes. Je convertis en km et minutes
              // pour que l'UI puisse l'afficher joliment à l'utilisateur.
              return {
                'distance': distanceMeters / 1000.0, // Convert to km
                'duration': (durationSeconds / 60.0).ceil(), // Convert to min
              };
            }
          }
        }
      }
      return null;
    } catch (e) {
      // C'est ma logique de "Graceful Degradation" (dégradation gracieuse).
      // Si on n'a plus de réseau, ou si l'API crash, je renvoie null silencieusement.
      // Le LocationService prendra le relais automatiquement avec le calcul local.
      return null;
    }
  }
}
