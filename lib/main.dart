import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'core/theme.dart';
import 'models/atm.dart';
import 'models/pharmacy.dart';
import 'services/sync_service.dart';
import 'services/ai_service.dart';
import 'services/settings_service.dart';
import 'views/home_screen.dart';

void main() async {
  // Ici je bloque l'écran de splash natif (FlutterNativeSplash). Pourquoi ?
  // Parce que je dois charger la base de données Isar et les configurations (Supabase, IA)
  // AVANT que le premier widget ne se dessine. L'utilisateur ne voit qu'un bel écran noir "UrgenceBKO".
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Je force l'orientation portrait. Une app d'urgence doit rester stable,
  // je ne veux pas que l'interface tourne dans tous les sens quand la personne court.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Initialisation Isar : C'est notre cerveau local. Je l'ouvre en lui passant
  // nos schémas (Tables) pour qu'il soit prêt à lire/écrire à la vitesse de la lumière.
  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [AtmSchema, PharmacySchema],
    directory: dir.path,
  );

  // Initialisation Supabase : C'est notre backend Cloud. Je le connecte pour que
  // le SyncService puisse tirer les dernières données fraîches des GAB et Pharmacies.
  await Supabase.initialize(
    url: 'https://wzhutjpoaxrjaonwfuom.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind6aHV0anBvYXhyamFvbndmdW9tIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODEzODU1MDYsImV4cCI6MjA5Njk2MTUwNn0.uNf0UmG6O6Rk2CyHmkucyc5JO3XU_HESM2x8Y1V2288',
  );

  // J'active l'instance Singleton de l'Intelligence Artificielle (Gemini).
  AiService.instance.init();

  // Je charge les préférences locales (Rayon de recherche, mode offline) 
  // que l'utilisateur avait sauvegardées la dernière fois.
  await SettingsService.instance.load();

  // Je lance la synchronisation des données (Cloud -> Local) en arrière-plan.
  // Cela n'empêche pas l'app de démarrer : on utilise l'ancien cache Isar en attendant !
  SyncService.instance.syncAll(isar);

  // Tout est prêt dans la mémoire. Je dis au système natif : "C'est bon,
  // retire le splash screen, on peut afficher l'interface".
  FlutterNativeSplash.remove();

  runApp(UrgenceBkoApp(isar: isar));
}

class UrgenceBkoApp extends StatelessWidget {
  final Isar isar;
  const UrgenceBkoApp({super.key, required this.isar});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UrgenceBKO',
      theme: AppTheme.darkTheme,
      home: HomeScreen(isar: isar),
      debugShowCheckedModeBanner: false,
    );
  }
}
