import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/client.dart';
import '../models/variety.dart';
import '../models/employee.dart';
import '../models/graft_record.dart';

class ViewScreen extends StatefulWidget {
  const ViewScreen({super.key});

  @override
  State<ViewScreen> createState() => _ViewScreenState();
}

class _ViewScreenState extends State<ViewScreen> {
  late Box<GraftRecord> graftBox;
  late Box<Client> clientBox;
  late Box<Variety> varietyBox;
  late Box<Employee> employeeBox;

  List<Client> clients = [];
  List<Variety> varieties = [];
  List<Employee> employees = [];

  @override
  void initState() {
    super.initState();
    graftBox = Hive.box<GraftRecord>('graft_records');
    clientBox = Hive.box<Client>('clients');
    varietyBox = Hive.box<Variety>('varieties');
    employeeBox = Hive.box<Employee>('employees');

    clients = clientBox.values.toList();
    varieties = varietyBox.values.toList();
    employees = employeeBox.values.toList();
  }

  Widget _buildTypeAheadField<T>({
    required String label,
    required TextEditingController controller,
    required List<T> source,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelected,
  }) {
    return TypeAheadField<T>(
      suggestionsCallback: (pattern) {
        return source
            .where((item) =>
                labelBuilder(item).toLowerCase().contains(pattern.toLowerCase()))
            .toList();
      },
      itemBuilder: (context, suggestion) {
        return ListTile(title: Text(labelBuilder(suggestion)));
      },
      onSuggestionSelected: (suggestion) {
        controller.text = labelBuilder(suggestion);
        onSelected(suggestion);
      },
      noItemsFoundBuilder: (_) =>
          const Padding(padding: EdgeInsets.all(8), child: Text('No match found')),
      textFieldConfiguration: TextFieldConfiguration(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  void _editRecord(GraftRecord record) {
    Client? selectedClient =
        clients.firstWhere((c) => c.clientName == record.client, orElse: () => clients.first);
    Variety? selectedVariety =
        varieties.firstWhere((v) => v.name == record.variety, orElse: () => varieties.first);
    Employee? selectedEmployee =
        employees.firstWhere((e) => e.name == record.employee, orElse: () => employees.first);

    final clientController = TextEditingController(text: record.client);
    final varietyController = TextEditingController(text: record.variety);
    final employeeController = TextEditingController(text: record.employee);
    final countController = TextEditingController(text: record.count.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Record'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTypeAheadField<Client>(
                label: 'Client',
                controller: clientController,
                source: clients,
                labelBuilder: (c) => c.clientName,
                onSelected: (c) => selectedClient = c,
              ),
              const SizedBox(height: 8),
              _buildTypeAheadField<Variety>(
                label: 'Variety',
                controller: varietyController,
                source: varieties,
                labelBuilder: (v) => v.name,
                onSelected: (v) => selectedVariety = v,
              ),
              const SizedBox(height: 8),
              _buildTypeAheadField<Employee>(
                label: 'Employee',
                controller: employeeController,
                source: employees,
                labelBuilder: (e) => e.name,
                onSelected: (e) => selectedEmployee = e,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: countController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'No. Grafted',
                  filled: true,
                  fillColor: Colors.grey,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final count = int.tryParse(countController.text) ?? 0;
              if (count <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Enter a valid number grafted')),
                );
                return;
              }

              // Update Hive record
              record.client = selectedClient!.clientName;
              record.variety = selectedVariety!.name;
              record.employee = selectedEmployee!.name;
              record.count = count;
              record.save();

              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Record updated')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.orange, // Orange navigation bar
        title: const Text(
          'View Graft Records',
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
      body: ValueListenableBuilder(
        valueListenable: graftBox.listenable(),
        builder: (context, Box<GraftRecord> box, _) {
          final records = box.values.toList().reversed.toList();

          if (records.isEmpty) {
            return const Center(child: Text('No records found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  title: Text(
                      '${record.client} - ${record.variety} (${record.employee})'),
                  subtitle: Text(
                      'No. Grafted: ${record.count}\nDate: ${record.date.toLocal().toString().split(" ")[0]}'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _editRecord(record),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          record.delete();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Record deleted')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
