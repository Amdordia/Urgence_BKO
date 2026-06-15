import 'package:isar/isar.dart';

part 'pharmacy.g.dart';

@collection
class Pharmacy {
  Id id = Isar.autoIncrement;

  late String uuid_supabase;
  late String nom;
  late String quartier;
  late double lat;
  late double lng;
  late String telephone;
  late bool estDeGarde;
}
