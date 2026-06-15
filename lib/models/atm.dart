import 'package:isar/isar.dart';

part 'atm.g.dart';

@collection
class Atm {
  Id id = Isar.autoIncrement;

  late String uuid_supabase;
  late String bankName;
  late String name;
  late double lat;
  late double lng;
  late bool isActive;
}
