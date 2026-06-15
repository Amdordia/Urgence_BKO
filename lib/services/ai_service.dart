import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../core/secrets.dart';

class AiService {
  // J'utilise le pattern Singleton ici. Pourquoi ? Parce que je ne veux instancier le service IA
  // qu'une seule fois dans toute l'application pour économiser de la mémoire.
  AiService._privateConstructor();
  static final AiService instance = AiService._privateConstructor();

  late final GenerativeModel _model;

  void init() {
    // J'initialise le modèle Gemini. Attention au nom du modèle : j'utilise gemini-1.5-flash
    // car c'est la version stable et ultra-rapide pour nos requêtes multimodales.
    _model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: Secrets.geminiApiKey,
    );
  }

  Future<String> analyzePrescription(Uint8List imageBytes) async {
    // Je définis ici le contexte (Prompt Engineering). Je suis très directif pour
    // forcer l'IA à me donner uniquement les médicaments.
    final prompt = TextPart("Tu es l'expert médical d'UrgenceBKO. Extrais uniquement les noms des médicaments lisibles sur cette ordonnance et formate-les sous forme de liste à puces claire et concise, sans commentaires superflus.");
    
    // Je prépare l'image sous forme de données binaires (DataPart) pour que l'IA puisse la "voir".
    final imageParts = [
      DataPart('image/jpeg', imageBytes),
    ];

    try {
      // J'envoie la requête combinée (Texte + Image) à Gemini. C'est ça le vrai multimodal !
      final response = await _model.generateContent([
        Content.multi([prompt, ...imageParts])
      ]);
      return response.text ?? 'Aucun texte extrait.';
    } catch (e) {
      print('Erreur analyzePrescription: $e');
      return 'Erreur d\'analyse : Vérifiez votre connexion internet.';
    }
  }

  Future<String> getEmergencyGuidance(String userProblem) async {
    // J'injecte le rôle d'assistant SOS. Le flag [CRITICAL] est mon astuce d'ingénieur
    // pour que l'UI sache quand déclencher l'alerte visuelle et haptique, sans avoir
    // besoin de parser des phrases complexes.
    final systemInstruction = "Tu es l'assistant de premiers secours d'UrgenceBKO au Mali. Donne des consignes de premiers soins extrêmement courtes, claires et vitales pour le problème mentionné. Sois direct. Si la situation est grave, termine obligatoirement ta réponse par le code exact : [CRITICAL]";
    
    final fullPrompt = '$systemInstruction\n\nProblème du patient : $userProblem';

    try {
      final response = await _model.generateContent([Content.text(fullPrompt)]);
      return response.text ?? 'Impossible de générer une réponse.';
    } catch (e) {
      print('Erreur getEmergencyGuidance: $e');
      return 'Erreur de l\'assistant : Vérifiez votre connexion.';
    }
  }
}
