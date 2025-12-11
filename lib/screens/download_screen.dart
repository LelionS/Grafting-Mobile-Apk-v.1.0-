import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/employee.dart';
import '../models/client.dart';
import '../models/variety.dart';

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  bool _loading = false;
  String _status = 'Press the download icon to fetch data.';
  String _searchQuery = '';

  List<Employee> employees = [];
  List<Client> clients = [];
  List<Variety> varieties = [];

  String? selectedEmployeeFilter;
  List<String> employeeFilterOptions = [];

  final Map<String, String> apiUrls = {
    "employees": "http://10.120.44.130:8080/api/employees/",
    "clients": "http://10.120.44.130:8080/api/clients/",
    "varieties": "http://10.120.44.130:8080/api/varieties/",
  };

  @override
  void initState() {
    super.initState();
    _loadExistingData();
  }

  void _loadExistingData() {
    final empBox = Hive.box<Employee>('employees');
    final cliBox = Hive.box<Client>('clients');
    final varBox = Hive.box<Variety>('varieties');

    setState(() {
      employees = empBox.values.toList();
      clients = cliBox.values.toList();
      varieties = varBox.values.toList();

      if (employees.isNotEmpty || clients.isNotEmpty || varieties.isNotEmpty) {
        _status = 'Showing previously downloaded data.';
      }

      _prepareEmployeeFilters();
    });
  }

  void _prepareEmployeeFilters() {
    final departments = employees.map((e) => e.department ?? 'Unknown').toSet().toList();
    setState(() {
      employeeFilterOptions = ['All', ...departments];
      selectedEmployeeFilter ??= 'All';
    });
  }

  Future<void> _saveJsonToFile(String filename, List data) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$filename.json');
      await file.writeAsString(jsonEncode(data));
    } catch (e) {
      print('Error saving file: $e');
    }
  }

  Future<void> _downloadData() async {
    setState(() {
      _loading = true;
      _status = 'Downloading data...';
    });

    try {
      // Employees
      final empResp = await http.get(Uri.parse(apiUrls['employees']!));
      if (empResp.statusCode == 200) {
        final List empList = jsonDecode(empResp.body);
        final box = Hive.box<Employee>('employees');
        await box.clear();
        employees = empList.map((e) => Employee.fromJson(e)).toList();
        for (var e in employees) box.add(e);
        await _saveJsonToFile('employees', empList);
        _prepareEmployeeFilters();
      }

      // Clients
      final cliResp = await http.get(Uri.parse(apiUrls['clients']!));
      if (cliResp.statusCode == 200) {
        final List cliList = jsonDecode(cliResp.body);
        final box = Hive.box<Client>('clients');
        await box.clear();
        clients = cliList.map((c) => Client.fromJson(c)).toList();
        for (var c in clients) box.add(c);
        await _saveJsonToFile('clients', cliList);
      }

      // Varieties
      final varResp = await http.get(Uri.parse(apiUrls['varieties']!));
      if (varResp.statusCode == 200) {
        final List varList = jsonDecode(varResp.body);
        final box = Hive.box<Variety>('varieties');
        await box.clear();
        varieties = varList.map((v) => Variety.fromJson(v)).toList();
        for (var v in varieties) box.add(v);
        await _saveJsonToFile('varieties', varList);
      }

      setState(() {
        _status = 'Data downloaded successfully!';
      });
    } catch (e) {
      setState(() {
        _status = 'Error downloading data: $e';
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  List<Widget> _buildEmployeeCategory() {
    List<Employee> filteredEmployees = employees;

    // Apply dropdown filter
    if (selectedEmployeeFilter != null && selectedEmployeeFilter != 'All') {
      filteredEmployees = filteredEmployees
          .where((e) => (e.department ?? 'Unknown') == selectedEmployeeFilter)
          .toList();
    }

    // Apply search
    if (_searchQuery.isNotEmpty) {
      filteredEmployees = filteredEmployees
          .where((e) => e.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    if (filteredEmployees.isEmpty) return [];

    return [
      Container(
        color: Colors.grey[200],
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Employees (${filteredEmployees.length})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            DropdownButton<String>(
              value: selectedEmployeeFilter,
              items: employeeFilterOptions
                  .map((opt) => DropdownMenuItem(
                        value: opt,
                        child: Text(opt),
                      ))
                  .toList(),
              onChanged: (val) {
                setState(() {
                  selectedEmployeeFilter = val;
                });
              },
            ),
          ],
        ),
      ),
      ...filteredEmployees.map(
        (e) => ListTile(
          title: Text('${e.name} (${e.payrollNumber})'),
          subtitle: e.department != null ? Text(e.department!) : null,
          tileColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          shape: const Border(
            bottom: BorderSide(color: Colors.grey, width: 0.3),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildCategory(String title, List items) {
    final filteredItems = _searchQuery.isEmpty
        ? items
        : items.where((item) {
            String value = '';
            if (item is Client) value = item.clientName;
            if (item is Variety) value = '${item.name} (${item.varietyCode})';
            return value.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

    if (filteredItems.isEmpty) return [];

    return [
      Container(
        color: Colors.grey[200],
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          '$title (${filteredItems.length})',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      ...filteredItems.map(
        (item) {
          String displayText = '';
          if (item is Client) displayText = item.clientName;
           if (item is Variety) displayText = '${item.name} (${item.varietyCode})';

          return ListTile(
            title: Text(displayText),
            tileColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            shape: const Border(
              bottom: BorderSide(color: Colors.grey, width: 0.3),
            ),
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.purple[50],
      appBar: AppBar(
        title: const Text('Download Data'),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: _loading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.download),
            onPressed: _loading ? null : _downloadData,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              _status,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                ..._buildEmployeeCategory(),
                ..._buildCategory('Clients', clients),
                ..._buildCategory('Varieties', varieties),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
