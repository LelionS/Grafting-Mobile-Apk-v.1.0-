import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import '../models/graft_record.dart';
import '../models/client.dart';
import '../models/variety.dart';
import '../models/employee.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late Box<GraftRecord> graftBox;
  late Box<Client> clientBox;
  late Box<Variety> varietyBox;
  late Box<Employee> employeeBox;

  bool syncing = false;
  String statusMessage = '';

  @override
  void initState() {
    super.initState();
    graftBox = Hive.box<GraftRecord>('graft_records');
    clientBox = Hive.box<Client>('clients');
    varietyBox = Hive.box<Variety>('varieties');
    employeeBox = Hive.box<Employee>('employees');
  }

  Future<void> _syncData() async {
    final records = graftBox.values.toList();

    if (records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No records to sync')),
      );
      return;
    }

    setState(() {
      syncing = true;
      statusMessage = 'Syncing ${records.length} records...';
    });

    int successCount = 0;

    for (var record in records) {
      try {
        // Look up IDs by matching names
        final clientObj = clientBox.values.firstWhere(
          (c) => c.clientName == record.client,
          orElse: () => throw Exception('Client not found'),
        );

        final varietyObj = varietyBox.values.firstWhere(
          (v) => v.name == record.variety,
          orElse: () => throw Exception('Variety not found'),
        );

        final employeeObj = employeeBox.values.firstWhere(
          (e) => e.name == record.employee,
          orElse: () => throw Exception('Employee not found'),
        );

        final payload = {
        'client': clientObj.id,
        'variety': varietyObj.id,
        'payroll_number': employeeObj.payrollNumber, 
        'number_grafts': record.count,
        'date': record.date.toIso8601String(),
      };


        final response = await http.post(
          Uri.parse('http://10.120.44.130:8080/api/daily-grafting/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          successCount++;
          await record.delete(); // remove successfully synced record
        } else {
          debugPrint(
              'Failed to sync record ${record.key}: ${response.statusCode} ${response.body}');
        }
      } catch (e) {
        debugPrint('Error syncing record ${record.key}: $e');
      }
    }

    setState(() {
      syncing = false;
      statusMessage = 'Sync completed. $successCount/${records.length} synced.';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(statusMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.orange, // Orange navigation bar
        title: const Text(
          'Sync Data',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white, // Ensure the text is readable
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Optional action button
            },
            color: Colors.white,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.sync, color: Colors.green),
                title: const Text('Sync Local Records'),
                subtitle: Text(
                    'Total records: ${graftBox.length}\n$statusMessage'),
                trailing: syncing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : ElevatedButton(
                        onPressed: _syncData,
                        child: const Text('Start Sync'),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: graftBox.listenable(),
                builder: (context, Box<GraftRecord> box, _) {
                  if (box.isEmpty) {
                    return const Center(
                        child: Text('No local records to display'));
                  }
                  return ListView.builder(
                    itemCount: box.length,
                    itemBuilder: (context, index) {
                      final record = box.getAt(index)!;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: ListTile(
                          title: Text(
                              '${record.client} - ${record.variety} (${record.employee})'),
                          subtitle: Text(
                              'No. Grafted: ${record.count}\nDate: ${record.date.toLocal().toString().split(" ")[0]}'),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
