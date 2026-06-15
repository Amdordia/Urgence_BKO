import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:isar/isar.dart';
import '../models/atm.dart';
import '../models/pharmacy.dart';

class SyncService {
  SyncService._privateConstructor();
  static final SyncService instance = SyncService._privateConstructor();

  Future<void> syncAll(Isar isar) async {
    await Future.wait([
      syncAtms(isar),
      syncPharmacies(isar),
    ]);
  }

  Future<void> syncAtms(Isar isar) async {
    try {
      final supabase = Supabase.instance.client;
      final response = await supabase.from('atms').select();

      final List<Atm> newAtms = (response as List).map((data) {
        return Atm()
          ..uuid_supabase = data['id']?.toString() ?? ''
          ..bankName = data['bank_name']?.toString() ?? 'Ecobank'
          ..name = data['name']?.toString() ?? 'GAB'
          ..lat = (data['lat'] as num?)?.toDouble() ?? 0.0
          ..lng = (data['lng'] as num?)?.toDouble() ?? 0.0
          ..isActive = data['is_active'] ?? true;
      }).toList();

      await isar.writeTxn(() async {
        await isar.atms.clear();
        await isar.atms.putAll(newAtms);
      });
    } catch (e) {
      print('Erreur de synchronisation (offline): $e');
    }
  }

  Future<void> syncPharmacies(Isar isar) async {
    try {
      final supabase = Supabase.instance.client;
      // On récupère en priorité les pharmacies de garde
      final response = await supabase.from('pharmacies').select().eq('est_de_garde', true);

      final List<Pharmacy> newPharmacies = (response as List).map((data) {
        return Pharmacy()
          ..uuid_supabase = data['id']?.toString() ?? ''
          ..nom = data['nom']?.toString() ?? 'Pharmacie'
          ..quartier = data['quartier']?.toString() ?? 'Inconnu'
          ..lat = (data['lat'] as num?)?.toDouble() ?? 0.0
          ..lng = (data['lng'] as num?)?.toDouble() ?? 0.0
          ..telephone = data['telephone']?.toString() ?? ''
          ..estDeGarde = data['est_de_garde'] ?? false;
      }).toList();

      await isar.writeTxn(() async {
        await isar.pharmacys.clear();
        await isar.pharmacys.putAll(newPharmacies);
      });
    } catch (e) {
      print('Erreur de synchronisation pharmacies (offline): $e');
    }
  }
}
