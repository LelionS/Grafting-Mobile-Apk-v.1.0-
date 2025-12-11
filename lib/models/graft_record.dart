import 'package:hive/hive.dart';

part 'graft_record.g.dart';

@HiveType(typeId: 3) // <-- Changed from 0 to 3
class GraftRecord extends HiveObject {
  @HiveField(0)
  String client;

  @HiveField(1)
  String variety;

  @HiveField(2)
  String employee;

  @HiveField(3)
  int count;

  @HiveField(4)
  DateTime date;

  GraftRecord({
    required this.client,
    required this.variety,
    required this.employee,
    required this.count,
    required this.date,
  });
}
