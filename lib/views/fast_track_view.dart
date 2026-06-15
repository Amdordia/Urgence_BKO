import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:isar/isar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../models/pharmacy.dart';
import '../services/ai_service.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';

class FastTrackView extends StatefulWidget {
  final Isar isar;
  final Uint8List imageBytes;

  const FastTrackView(
      {super.key, required this.isar, required this.imageBytes});

  @override
  State<FastTrackView> createState() => _FastTrackViewState();
}

class _FastTrackViewState extends State<FastTrackView> {
  String? extractedText;
  List<Pharmacy> pharmacies = [];
  Position? currentPosition;
  bool isProcessing = true;
  String _statusMessage = 'Analyse de l\'ordonnance en cours...';

  @override
  void initState() {
    super.initState();
    _processPrescription();
  }

  Future<void> _processPrescription() async {
    try {
      setState(() => _statusMessage = 'Gemini IA analyse l\'ordonnance...');
      final text =
          await AiService.instance.analyzePrescription(widget.imageBytes);

      setState(() => _statusMessage = 'Localisation des pharmacies proches...');
      final position = await LocationService.instance.getCurrentPosition();
      final localPharmacies =
          await widget.isar.pharmacys.where().findAll();

      if (position != null) {
        localPharmacies.sort((a, b) {
          final distA = LocationService.instance.calculateDistance(
              position.latitude, position.longitude, a.lat, a.lng);
          final distB = LocationService.instance.calculateDistance(
              position.latitude, position.longitude, b.lat, b.lng);
          return distA.compareTo(distB);
        });
      }

      // Filtre par rayon
      final radius = SettingsService.instance.searchRadiusKm;
      final filtered = position == null
          ? localPharmacies
          : localPharmacies.where((p) {
              final dist = LocationService.instance.calculateDistance(
                  position.latitude, position.longitude, p.lat, p.lng);
              return dist <= radius;
            }).toList();

      setState(() {
        extractedText = text;
        pharmacies = filtered;
        currentPosition = position;
        isProcessing = false;
      });
    } catch (e) {
      setState(() {
        extractedText = 'Erreur lors de l\'analyse : $e';
        isProcessing = false;
      });
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    HapticFeedback.mediumImpact();
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'\s+'), '');
    final Uri launchUri = Uri(scheme: 'tel', path: cleanNumber);
    if (await canLaunchUrl(launchUri)) await launchUrl(launchUri);
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    HapticFeedback.mediumImpact();
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'\s+'), '');
    final message =
        'Bonjour, voici ma commande d\'urgence pour les médicaments suivants :\n\n${extractedText ?? ''}';
    final urlString =
        'https://wa.me/$cleanNumber?text=${Uri.encodeComponent(message)}';
    final Uri launchUri = Uri.parse(urlString);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchNavigation(double lat, double lng) async {
    HapticFeedback.mediumImpact();
    final Uri launchUri =
        Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildDistanceWidget(double lat, double lng) {
    if (currentPosition == null) return const SizedBox.shrink();

    if (SettingsService.instance.offlineMode) {
      final dist = LocationService.instance.calculateDistance(
          currentPosition!.latitude, currentPosition!.longitude, lat, lng);
      return Text('${dist.toStringAsFixed(1)} km (Hors-ligne)',
          style: const TextStyle(
              color: AppTheme.secondaryRed,
              fontSize: 12,
              fontWeight: FontWeight.w600));
    }

    return FutureBuilder<Map<String, dynamic>>(
      future: LocationService.instance.getSmartDistanceAndEta(
        currentPosition!.latitude,
        currentPosition!.longitude,
        lat,
        lng,
      ),
      builder: (context, snapshot) {
        String display = '...';
        if (snapshot.hasData) {
          final d = snapshot.data!;
          final double dist = d['distance'];
          final String mode = d['mode'];
          display = mode == 'ors' && d['duration'] != null
              ? '${dist.toStringAsFixed(1)} km · ⏱ ${d['duration']} min'
              : '${dist.toStringAsFixed(1)} km (vol d\'oiseau)';
        }
        return Text(display,
            style: const TextStyle(
                color: AppTheme.secondaryRed,
                fontSize: 12,
                fontWeight: FontWeight.w600));
      },
    );
  }

  Widget _buildPharmacyCard(Pharmacy pharmacy, int index) {
    return Card(
      color: Colors.white.withOpacity(0.04),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppTheme.primaryBlueGreen.withOpacity(0.3), width: 1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.secondaryRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.local_pharmacy_outlined,
                  color: AppTheme.secondaryRed, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pharmacy.nom,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(pharmacy.quartier,
                      style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 4),
                  _buildDistanceWidget(pharmacy.lat, pharmacy.lng),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _miniActionButton(
                    icon: Icons.directions_outlined,
                    color: AppTheme.primaryBlueGreen,
                    onPressed: () => _launchNavigation(pharmacy.lat, pharmacy.lng)),
                const SizedBox(height: 4),
                _miniActionButton(
                    icon: Icons.phone_outlined,
                    color: AppTheme.primaryBlueGreen,
                    onPressed: pharmacy.telephone.isNotEmpty
                        ? () => _makePhoneCall(pharmacy.telephone)
                        : null),
                const SizedBox(height: 4),
                _miniActionButton(
                    icon: Icons.chat_outlined,
                    color: Colors.green,
                    onPressed: pharmacy.telephone.isNotEmpty
                        ? () => _openWhatsApp(pharmacy.telephone)
                        : null),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fade(duration: 300.ms, delay: (index * 60).ms)
        .slideY(begin: 0.1, curve: Curves.easeOut, delay: (index * 60).ms);
  }

  Widget _miniActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 18, color: onPressed != null ? color : Colors.white12),
        style: IconButton.styleFrom(
          backgroundColor: onPressed != null ? color.withOpacity(0.1) : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        elevation: 0,
        title: const Text(
          'Fast-Track Ordonnance',
          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: isProcessing
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppTheme.primaryBlueGreen),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _statusMessage,
                    style: const TextStyle(color: Colors.white54, fontSize: 15),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // --- Résultat IA ---
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppTheme.secondaryRed.withOpacity(0.3), width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.secondaryRed.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.medication_outlined,
                                color: AppTheme.secondaryRed, size: 18),
                          ),
                          const SizedBox(width: 10),
                          const Text('Médicaments détectés',
                              style: TextStyle(
                                  color: AppTheme.secondaryRed,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        extractedText ?? 'Aucun médicament détecté.',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 15, height: 1.6),
                      ),
                    ],
                  ),
                ).animate().fade(duration: 400.ms).slideY(begin: -0.1, curve: Curves.easeOut),

                // --- Label section pharmacies ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      const Text(
                        'PHARMACIES DE GARDE PROCHES',
                        style: TextStyle(
                            color: AppTheme.primaryBlueGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlueGreen.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${pharmacies.length}',
                          style: const TextStyle(
                              color: AppTheme.primaryBlueGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ).animate().fade(duration: 300.ms, delay: 200.ms),

                // --- Liste des pharmacies ---
                Expanded(
                  child: pharmacies.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.local_pharmacy_outlined,
                                  size: 48, color: Colors.white12),
                              SizedBox(height: 12),
                              Text('Aucune pharmacie dans ce rayon.',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 15)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: pharmacies.length,
                          itemBuilder: (context, index) =>
                              _buildPharmacyCard(pharmacies[index], index),
                        ),
                ),
              ],
            ),
    );
  }
}
