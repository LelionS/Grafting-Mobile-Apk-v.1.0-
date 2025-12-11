import 'package:hive/hive.dart';
part 'client.g.dart';

@HiveType(typeId: 1)
class Client extends HiveObject {
  @HiveField(0)
  int id;

  @HiveField(1)
  int clientNumber;

  @HiveField(2)
  String clientName;

  @HiveField(3)
  String deliveryPoint;

  Client({
    required this.id,
    required this.clientNumber,
    required this.clientName,
    required this.deliveryPoint,
  });

  factory Client.fromJson(Map<String, dynamic> json) => Client(
        id: json['id'],
        clientNumber: json['client_number'],
        clientName: json['client_name'],
        deliveryPoint: json['delivery_point'] ?? '',
      );
}
