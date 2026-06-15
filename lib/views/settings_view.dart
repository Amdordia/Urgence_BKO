import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../services/settings_service.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  double _searchRadius = SettingsService.instance.searchRadiusKm;
  bool _offlineMode = SettingsService.instance.offlineMode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      children: [
        // --- En-tête ---
        const Text(
          'Paramètres',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ).animate().fade(duration: 400.ms).slideY(begin: -0.2, curve: Curves.easeOut),
        const SizedBox(height: 8),
        const Text(
          'Personnalisez votre expérience UrgenceBKO.',
          style: TextStyle(color: Colors.white54, fontSize: 14),
        ).animate().fade(duration: 400.ms, delay: 100.ms),
        const SizedBox(height: 32),

        // --- Section Géolocalisation ---
        _buildSectionTitle('Géolocalisation').animate().fade(duration: 400.ms, delay: 150.ms),
        const SizedBox(height: 12),
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Rayon de recherche',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlueGreen.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.primaryBlueGreen.withOpacity(0.5)),
                    ),
                    child: Text(
                      '${_searchRadius.toInt()} km',
                      style: const TextStyle(
                        color: AppTheme.primaryBlueGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Distance max. pour afficher les résultats.',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppTheme.primaryBlueGreen,
                  inactiveTrackColor: Colors.white12,
                  thumbColor: AppTheme.primaryBlueGreen,
                  overlayColor: AppTheme.primaryBlueGreen.withOpacity(0.2),
                  trackHeight: 3.0,
                ),
                child: Slider(
                  value: _searchRadius,
                  min: 1,
                  max: 20,
                  divisions: 19,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    setState(() => _searchRadius = value);
                  },
                  onChangeEnd: (value) async {
                    await SettingsService.instance.setSearchRadius(value);
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('1 km', style: TextStyle(color: Colors.white38, fontSize: 11)),
                  Text('20 km', style: TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ],
          ),
        ).animate().fade(duration: 400.ms, delay: 200.ms).slideY(begin: 0.1, curve: Curves.easeOut),
        const SizedBox(height: 32),

        // --- Section Réseau ---
        _buildSectionTitle('Réseau & Données').animate().fade(duration: 400.ms, delay: 250.ms),
        const SizedBox(height: 12),
        _buildCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _offlineMode 
                      ? AppTheme.secondaryRed.withOpacity(0.15) 
                      : AppTheme.primaryBlueGreen.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _offlineMode ? Icons.wifi_off : Icons.wifi,
                  color: _offlineMode ? AppTheme.secondaryRed : AppTheme.primaryBlueGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mode Hors-Ligne Forcé',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _offlineMode 
                          ? 'Actif — Données uniquement locales (Isar).'
                          : 'Inactif — Synchro Cloud & ORS activées.',
                      style: const TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _offlineMode,
                activeColor: AppTheme.primaryBlueGreen,
                activeTrackColor: AppTheme.primaryBlueGreen.withOpacity(0.3),
                inactiveThumbColor: Colors.white38,
                inactiveTrackColor: Colors.white12,
                onChanged: (value) async {
                  HapticFeedback.mediumImpact();
                  setState(() => _offlineMode = value);
                  await SettingsService.instance.setOfflineMode(value);
                },
              ),
            ],
          ),
        ).animate().fade(duration: 400.ms, delay: 300.ms).slideY(begin: 0.1, curve: Curves.easeOut),
        const SizedBox(height: 32),

        // --- Section À Propos ---
        _buildSectionTitle('À Propos').animate().fade(duration: 400.ms, delay: 350.ms),
        const SizedBox(height: 12),
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header PERFECT_Dev
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryBlueGreen, Color(0xFF004D40)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text('PD',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              letterSpacing: -0.5)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PERFECT_Dev',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              letterSpacing: -0.3),
                        ),
                        Text(
                          'Lead Développeur · ANNOORA',
                          style: TextStyle(
                              color: AppTheme.primaryBlueGreen.withOpacity(0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: Colors.white10, height: 1),
              const SizedBox(height: 14),
              const Text(
                '"Structurer la logique, coder l\'innovation."',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    height: 1.5),
              ),
              const SizedBox(height: 14),
              const Divider(color: Colors.white10, height: 1),
              const SizedBox(height: 14),
              _buildInfoRow(Icons.phone_outlined, 'Contact', '+223 77 34 11 40'),
              const Divider(color: Colors.white10, height: 20),
              _buildInfoRow(Icons.business_outlined, 'Agence', 'ANNOORA'),
              const Divider(color: Colors.white10, height: 20),
              _buildInfoRow(Icons.location_city_outlined, 'Ville', 'Bamako, Mali'),
              const Divider(color: Colors.white10, height: 20),
              _buildInfoRow(Icons.code_outlined, 'Stack', 'Flutter · Isar · Supabase · Gemini'),
              const Divider(color: Colors.white10, height: 20),
              _buildInfoRow(Icons.apps_outlined, 'Application', 'UrgenceBKO v1.0.0'),
            ],
          ),
        ).animate().fade(duration: 400.ms, delay: 400.ms).slideY(begin: 0.1, curve: Curves.easeOut),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: AppTheme.primaryBlueGreen,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: child,
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.white38, size: 18),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 14)),
        const Spacer(),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
