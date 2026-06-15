import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:isar/isar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../models/pharmacy.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';

class PharmaciesView extends StatefulWidget {
  final Isar isar;
  const PharmaciesView({super.key, required this.isar});

  @override
  State<PharmaciesView> createState() => _PharmaciesViewState();
}

class _PharmaciesViewState extends State<PharmaciesView> {
  List<Pharmacy> pharmacies = [];
  Position? currentPosition;
  bool isLoading = true;
  StreamSubscription<void>? _pharmacySubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
    _pharmacySubscription = widget.isar.pharmacys.watchLazy().listen((_) => _loadData());
  }

  @override
  void dispose() {
    _pharmacySubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final position = await LocationService.instance.getCurrentPosition();
      final localPharmacies = await widget.isar.pharmacys.where().findAll();
      final radius = SettingsService.instance.searchRadiusKm;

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
      final filtered = position == null
          ? localPharmacies
          : localPharmacies.where((p) {
              final dist = LocationService.instance.calculateDistance(
                  position.latitude, position.longitude, p.lat, p.lng);
              return dist <= radius;
            }).toList();

      setState(() {
        pharmacies = filtered;
        currentPosition = position;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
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
    final Uri launchUri = Uri.parse('https://wa.me/$cleanNumber');
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchNavigation(double lat, double lng) async {
    HapticFeedback.mediumImpact();
    final Uri launchUri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildDistanceWidget(double lat, double lng) {
    if (SettingsService.instance.offlineMode || currentPosition == null) {
      if (currentPosition == null) return const SizedBox.shrink();
      final dist = LocationService.instance.calculateDistance(
          currentPosition!.latitude, currentPosition!.longitude, lat, lng);
      return Text(
        '${dist.toStringAsFixed(1)} km  (Hors-ligne)',
        style: const TextStyle(color: AppTheme.secondaryRed, fontSize: 13, fontWeight: FontWeight.bold),
      );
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
              ? '${dist.toStringAsFixed(1)} km · ⏱ ${d['duration']} min (Voiture)'
              : '${dist.toStringAsFixed(1)} km (À vol d\'oiseau)';
        }
        return Text(
          display,
          style: const TextStyle(color: AppTheme.secondaryRed, fontSize: 13, fontWeight: FontWeight.bold),
        );
      },
    );
  }

  Widget _buildPharmacyCard(Pharmacy pharmacy, int index) {
    return Card(
      color: Colors.white.withOpacity(0.04),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14.0),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppTheme.primaryBlueGreen.withOpacity(0.3), width: 1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => HapticFeedback.lightImpact(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryRed.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.local_pharmacy_outlined,
                        color: AppTheme.secondaryRed, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pharmacy.nom,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.3),
                        ),
                        const SizedBox(height: 4),
                        Text(pharmacy.quartier,
                            style: const TextStyle(color: Colors.white54, fontSize: 13)),
                        const SizedBox(height: 6),
                        _buildDistanceWidget(pharmacy.lat, pharmacy.lng),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: Colors.white10, height: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildActionButton(
                      icon: Icons.directions_outlined,
                      color: AppTheme.primaryBlueGreen,
                      label: 'Itinéraire',
                      onPressed: () => _launchNavigation(pharmacy.lat, pharmacy.lng)),
                  const SizedBox(width: 8),
                  _buildActionButton(
                      icon: Icons.phone_outlined,
                      color: AppTheme.primaryBlueGreen,
                      label: 'Appeler',
                      onPressed: pharmacy.telephone.isNotEmpty
                          ? () => _makePhoneCall(pharmacy.telephone)
                          : null),
                  const SizedBox(width: 8),
                  _buildActionButton(
                      icon: Icons.chat_outlined,
                      color: Colors.green,
                      label: 'WhatsApp',
                      onPressed: pharmacy.telephone.isNotEmpty
                          ? () => _openWhatsApp(pharmacy.telephone)
                          : null),
                ],
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fade(duration: 300.ms, delay: (index * 60).ms)
        .slideY(begin: 0.1, curve: Curves.easeOut, delay: (index * 60).ms);
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: onPressed != null ? color : Colors.white24),
      label: Text(label,
          style: TextStyle(
              fontSize: 12,
              color: onPressed != null ? color : Colors.white24,
              fontWeight: FontWeight.w600)),
      style: TextButton.styleFrom(
        backgroundColor: color.withOpacity(onPressed != null ? 0.08 : 0.03),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.secondaryRed));
    }

    if (pharmacies.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.local_pharmacy_outlined, size: 64, color: Colors.white12),
            const SizedBox(height: 16),
            const Text('Aucune pharmacie de garde dans ce rayon.',
                style: TextStyle(color: Colors.white38, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Augmentez le rayon dans les Paramètres.',
                style: TextStyle(color: Colors.white24, fontSize: 13)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.secondaryRed,
      backgroundColor: AppTheme.darkBackground,
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: pharmacies.length,
        itemBuilder: (context, index) => _buildPharmacyCard(pharmacies[index], index),
      ),
    );
  }
}
