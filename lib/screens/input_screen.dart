import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:hive/hive.dart';
import '../models/client.dart';
import '../models/variety.dart';
import '../models/employee.dart';
import '../models/graft_record.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  Client? selectedClient;
  Variety? selectedVariety;
  Employee? selectedEmployee;
  int? numberGrafted;
  DateTime entryDate = DateTime.now();

  List<Client> clients = [];
  List<Variety> varieties = [];
  List<Employee> employees = [];

  final _clientController = TextEditingController();
  final _varietyController = TextEditingController();
  final _employeeController = TextEditingController();
  final _graftController = TextEditingController();

  late Box<GraftRecord> graftBox;

  @override
  void initState() {
    super.initState();
    _loadLocalData();

    graftBox = Hive.box<GraftRecord>('graft_records');

    // Keep TypeAhead behavior, auto-select employee
    _employeeController.addListener(() {
      final text = _employeeController.text.trim().toLowerCase();
      final match = employees.firstWhere(
        (e) => e.name.toLowerCase() == text,
        orElse: () => Employee(
          id: -1,
          name: '',
          payrollNumber: 0,
          designation: '',
          department: '',
        ),
      );
      setState(() {
        selectedEmployee = match.id != -1 ? match : null;
      });
    });
  }

  @override
  void dispose() {
    _clientController.dispose();
    _varietyController.dispose();
    _employeeController.dispose();
    _graftController.dispose();
    super.dispose();
  }

  void _loadLocalData() {
    try {
      final clientBox = Hive.box<Client>('clients');
      final varietyBox = Hive.box<Variety>('varieties');
      final employeeBox = Hive.box<Employee>('employees');

      clients = clientBox.values.toList();
      varieties = varietyBox.values.toList();
      employees = employeeBox.values.toList();

      if (clients.isNotEmpty && selectedClient == null) {
        selectedClient = clients.first;
        _clientController.text = selectedClient!.clientName;
      }
      if (varieties.isNotEmpty && selectedVariety == null) {
        selectedVariety = varieties.first;
        _varietyController.text = selectedVariety!.name;
      }

      setState(() {});
    } catch (e) {
      debugPrint('Error loading local data: $e');
    }
  }

  void _saveEntry() {
    // Parse numberGrafted directly from controller
    final graftText = _graftController.text.trim();
    final graftCount = int.tryParse(graftText) ?? 0;

    if (selectedClient == null ||
        selectedVariety == null ||
        selectedEmployee == null ||
        graftCount <= 0) {
      debugPrint('Cannot save: missing fields.');
      debugPrint('Client: $selectedClient');
      debugPrint('Variety: $selectedVariety');
      debugPrint('Employee: $selectedEmployee');
      debugPrint('Number Grafted: $graftCount');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill all fields before saving')),
      );
      return;
    }

    // Debug print entered values
    debugPrint('Saving record locally:');
    debugPrint('Client: ${selectedClient!.clientName}');
    debugPrint('Variety: ${selectedVariety!.name}');
    debugPrint('Employee: ${selectedEmployee!.name}');
    debugPrint('Payroll: ${selectedEmployee!.payrollNumber}');
    debugPrint('Number Grafted: $graftCount');
    debugPrint('Date: $entryDate');

    final record = GraftRecord(
      client: selectedClient!.clientName,
      variety: selectedVariety!.name,
      employee: selectedEmployee!.name,
      count: graftCount,
      date: entryDate,
    );

    graftBox.add(record);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Record saved locally')),
    );

    // Reset only employee and number fields
    setState(() {
      selectedEmployee = null;
      numberGrafted = null;
      _employeeController.clear();
      _graftController.clear();
      entryDate = DateTime.now();
    });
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

  @override
  Widget build(BuildContext context) {
    final canSave = selectedClient != null &&
        selectedVariety != null &&
        selectedEmployee != null &&
        int.tryParse(_graftController.text.trim()) != null &&
        int.tryParse(_graftController.text.trim())! > 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.orange, // Orange navigation bar
        title: const Text(
          'Data Entry',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Client & Variety
            Card(
              elevation: 2,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildTypeAheadField<Client>(
                      label: 'Select or Search Client',
                      controller: _clientController,
                      source: clients,
                      labelBuilder: (c) => c.clientName,
                      onSelected: (c) => setState(() => selectedClient = c),
                    ),
                    const SizedBox(height: 12),
                    _buildTypeAheadField<Variety>(
                      label: 'Select or Search Variety',
                      controller: _varietyController,
                      source: varieties,
                      labelBuilder: (v) => v.name,
                      onSelected: (v) => setState(() => selectedVariety = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Employee & Number Grafted
            Card(
              elevation: 2,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Data Entry',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _buildTypeAheadField<Employee>(
                      label: 'Select or Search Employee',
                      controller: _employeeController,
                      source: employees,
                      labelBuilder: (e) => e.name,
                      onSelected: (e) => setState(() => selectedEmployee = e),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _graftController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Number Grafted',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onChanged: (v) => setState(() {
                        numberGrafted = int.tryParse(v) ?? 0;
                      }),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: canSave ? _saveEntry : null,
                            icon: const Icon(Icons.save),
                            label: const Text('Save'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                selectedEmployee = null;
                                numberGrafted = null;
                                _employeeController.clear();
                                _graftController.clear();
                              });
                            },
                            icon: const Icon(Icons.clear),
                            label: const Text('Clear Entry'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
