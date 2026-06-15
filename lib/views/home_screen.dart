import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:isar/isar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../models/atm.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';
import 'pharmacies_view.dart';
import 'fast_track_view.dart';
import 'sos_assistant_view.dart';
import 'settings_view.dart';

class HomeScreen extends StatefulWidget {
  final Isar isar;
  const HomeScreen({super.key, required this.isar});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  Position? _currentPosition;
  List<Atm> _atms = [];
  bool _isLoadingAtms = true;
  StreamSubscription<void>? _atmSubscription;

  @override
  void initState() {
    super.initState();
    _initData();
    _atmSubscription = widget.isar.atms.watchLazy().listen((_) => _loadAtms());
  }

  @override
  void dispose() {
    _atmSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initData() async {
    _currentPosition = await LocationService.instance.getCurrentPosition();
    _loadAtms();
  }

  void _loadAtms() {
    final allAtms = widget.isar.atms.where().findAllSync();
    final radius = SettingsService.instance.searchRadiusKm;

    if (_currentPosition != null) {
      allAtms.sort((a, b) {
        final distA = LocationService.instance.calculateDistance(
            _currentPosition!.latitude, _currentPosition!.longitude, a.lat, a.lng);
        final distB = LocationService.instance.calculateDistance(
            _currentPosition!.latitude, _currentPosition!.longitude, b.lat, b.lng);
        return distA.compareTo(distB);
      });
    }

    // Filtrage par rayon
    final filtered = _currentPosition == null
        ? allAtms
        : allAtms.where((atm) {
            final dist = LocationService.instance.calculateDistance(
                _currentPosition!.latitude, _currentPosition!.longitude, atm.lat, atm.lng);
            return dist <= radius;
          }).toList();

    setState(() {
      _atms = filtered;
      _isLoadingAtms = false;
    });
  }

  Future<void> _launchNavigation(double lat, double lng) async {
    HapticFeedback.mediumImpact();
    final String url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildAtmCard(Atm atm, int index) {
    final card = Card(
      color: Colors.white.withOpacity(0.04),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppTheme.primaryBlueGreen.withOpacity(0.35), width: 1),
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => HapticFeedback.lightImpact(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlueGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.atm, color: AppTheme.primaryBlueGreen, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(atm.name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            letterSpacing: -0.3)),
                    const SizedBox(height: 2),
                    Text(atm.bankName,
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    if (_currentPosition != null)
                      _buildDistanceWidget(atm.lat, atm.lng),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.directions_outlined, color: AppTheme.primaryBlueGreen, size: 22),
                onPressed: () => _launchNavigation(atm.lat, atm.lng),
              ),
            ],
          ),
        ),
      ),
    );

    return card
        .animate()
        .fade(duration: 300.ms, delay: (index * 60).ms)
        .slideY(begin: 0.12, curve: Curves.easeOut, delay: (index * 60).ms);
  }

  Widget _buildDistanceWidget(double lat, double lng) {
    if (SettingsService.instance.offlineMode) {
      final dist = LocationService.instance.calculateDistance(
          _currentPosition!.latitude, _currentPosition!.longitude, lat, lng);
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '${dist.toStringAsFixed(1)} km  (Hors-ligne)',
          style: const TextStyle(color: AppTheme.secondaryRed, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      );
    }

    return FutureBuilder<Map<String, dynamic>>(
      future: LocationService.instance.getSmartDistanceAndEta(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        lat,
        lng,
      ),
      builder: (context, snapshot) {
        String display = '...';
        if (snapshot.hasData) {
          final d = snapshot.data!;
          final double dist = d['distance'];
          final String mode = d['mode'];
          if (mode == 'ors' && d['duration'] != null) {
            display = '${dist.toStringAsFixed(1)} km · ⏱ ${d['duration']} min';
          } else {
            display = '${dist.toStringAsFixed(1)} km (vol d\'oiseau)';
          }
        }
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(display,
              style: const TextStyle(
                  color: AppTheme.secondaryRed, fontSize: 11, fontWeight: FontWeight.w600)),
        );
      },
    );
  }

  Widget _buildAtmView() {
    if (_isLoadingAtms) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlueGreen));
    }
    if (_atms.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.atm, size: 64, color: Colors.white12),
            const SizedBox(height: 16),
            const Text('Aucun GAB dans ce rayon.', style: TextStyle(color: Colors.white38, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Augmentez le rayon dans les Paramètres.',
                style: TextStyle(color: Colors.white24, fontSize: 13)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppTheme.primaryBlueGreen,
      backgroundColor: AppTheme.darkBackground,
      onRefresh: () async => _initData(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: _atms.length,
        itemBuilder: (context, index) => _buildAtmCard(_atms[index], index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                  text: 'Urgence',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w300, fontSize: 22)),
              TextSpan(
                  text: 'BKO',
                  style: TextStyle(
                      color: AppTheme.primaryBlueGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 22)),
            ],
          ),
        ),
        actions: [
          // Indicateur offline
          if (SettingsService.instance.offlineMode)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(Icons.wifi_off, color: AppTheme.secondaryRed, size: 20),
            ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildAtmView(),
          PharmaciesView(isar: widget.isar),
          const SettingsView(),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            HapticFeedback.heavyImpact();
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (bottomSheetContext) {
                return Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const Text('SOS Intelligence Artificielle',
                                  style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                      letterSpacing: 1.5,
                                      fontWeight: FontWeight.bold))
                              .animate()
                              .fade(duration: 300.ms),
                          const SizedBox(height: 16),
                          _buildSosOption(
                            context: context,
                            bottomSheetContext: bottomSheetContext,
                            icon: Icons.document_scanner_outlined,
                            color: AppTheme.primaryBlueGreen,
                            title: 'Scanner une Ordonnance',
                            subtitle: 'Analyse IA + Fast-Track pharmacies',
                            delay: 0,
                            onTap: () async {
                              Navigator.pop(bottomSheetContext);
                              final picker = ImagePicker();
                              final image = await picker.pickImage(source: ImageSource.camera);
                              if (image != null && context.mounted) {
                                final bytes = await image.readAsBytes();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (ctx) => FastTrackView(
                                        isar: widget.isar, imageBytes: bytes),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          _buildSosOption(
                            context: context,
                            bottomSheetContext: bottomSheetContext,
                            icon: Icons.emergency_outlined,
                            color: AppTheme.secondaryRed,
                            title: 'Assistant SOS Vocal',
                            subtitle: 'Premiers secours guidés par l\'IA',
                            delay: 80,
                            onTap: () {
                              Navigator.pop(bottomSheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (ctx) => const SosAssistantView()),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
          backgroundColor: AppTheme.secondaryRed,
          icon: const Icon(Icons.emergency, size: 26, color: Colors.white),
          label: const Text('SOS IA',
              style: TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          elevation: 10,
        )
            .animate(onPlay: (controller) => controller.repeat(reverse: true))
            .scaleXY(end: 1.05, duration: 1200.ms, curve: Curves.easeInOut),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF111111),
        selectedItemColor: AppTheme.primaryBlueGreen,
        unselectedItemColor: Colors.white30,
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        onTap: (index) {
          HapticFeedback.lightImpact();
          setState(() => _currentIndex = index);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.credit_card_outlined), label: 'Liquidité'),
          BottomNavigationBarItem(icon: Icon(Icons.local_pharmacy_outlined), label: 'Santé'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Réglages'),
        ],
      ),
    );
  }

  Widget _buildSosOption({
    required BuildContext context,
    required BuildContext bottomSheetContext,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required int delay,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: color.withOpacity(0.6), size: 16),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fade(duration: 300.ms, delay: delay.ms)
        .slideY(begin: 0.1, curve: Curves.easeOut, delay: delay.ms);
  }
}
