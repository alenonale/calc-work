import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('it_IT', null);
  runApp(const OreApp());
}

class OreApp extends StatelessWidget {
  const OreApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal, surface: const Color(0xFFF2F7F6)),
      ),
      home: const OrePage(),
    );
  }
}

class WorkRow {
  DateTime date;
  TimeOfDay start;
  TimeOfDay end;

  WorkRow(this.date, this.start, this.end);

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'startHour': start.hour,
    'startMinute': start.minute,
    'endHour': end.hour,
    'endMinute': end.minute,
  };

  factory WorkRow.fromJson(Map<String, dynamic> json) => WorkRow(
    DateTime.parse(json['date']),
    TimeOfDay(hour: json['startHour'], minute: json['startMinute']),
    TimeOfDay(hour: json['endHour'], minute: json['endMinute']),
  );

  int get minutiTotali {
    int s = start.hour * 60 + start.minute;
    int e = end.hour * 60 + end.minute;
    if (e < s) e += 24 * 60;
    return e - s;
  }

  String get oreFormattate {
    int m = minutiTotali;
    return "${m ~/ 60}h ${m % 60}m";
  }
}

class OrePage extends StatefulWidget {
  const OrePage({super.key});
  @override
  State<OrePage> createState() => _OrePageState();
}

class _OrePageState extends State<OrePage> {
  List<WorkRow> rows = [];
  DateTime selectedDate = DateTime.now();
  TimeOfDay start = const TimeOfDay(hour: 09, minute: 00);
  TimeOfDay end = const TimeOfDay(hour: 18, minute: 00);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    String encodedData = json.encode(rows.map((r) => r.toJson()).toList());
    await prefs.setString('lavori_salvati', encodedData);
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedData = prefs.getString('lavori_salvati');
    if (savedData != null) {
      setState(() {
        Iterable l = json.decode(savedData);
        rows = List<WorkRow>.from(l.map((model) => WorkRow.fromJson(model)));
      });
    }
  }

  void addRow() {
    setState(() {
      rows.insert(0, WorkRow(selectedDate, start, end));
    });
    _saveData();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Sessione registrata con successo!"), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestione Ore")),
      drawer: Drawer(
        child: Column(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.teal),
              child: Center(child: Icon(Icons.timer_outlined, size: 70, color: Colors.white)),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text("Nuovo Inserimento"),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text("Cronologia"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => HistoryPage(rows: rows, onUpdate: (newList) {
                  setState(() => rows = newList);
                  _saveData();
                })));
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildInputSection(),
          const Spacer(),
          _buildBottomSummary(),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]
      ),
      child: Column(
        children: [
          _pickerRow("Giorno", DateFormat('dd/MM/yyyy').format(selectedDate), Icons.event, () async {
            final d = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2024), lastDate: DateTime(2030));
            if (d != null) setState(() => selectedDate = d);
          }),
          const Divider(height: 30),
          _pickerRow("Ora Inizio", start.format(context), Icons.play_arrow_rounded, () async {
            final t = await showTimePicker(context: context, initialTime: start);
            if (t != null) setState(() => start = t);
          }),
          const SizedBox(height: 15),
          _pickerRow("Ora Fine", end.format(context), Icons.stop_rounded, () async {
            final t = await showTimePicker(context: context, initialTime: end);
            if (t != null) setState(() => end = t);
          }),
          const SizedBox(height: 25),
          // NUOVO TASTO REGISTRA DENTRO L'INSERIMENTO
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: addRow,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text("REGISTRA SESSIONE"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _pickerRow(String label, String value, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Row(children: [Icon(icon, color: Colors.teal), const SizedBox(width: 15), Text(label), const Spacer(), Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))]),
    );
  }

  Widget _buildBottomSummary() {
    int tot = rows.fold(0, (sum, r) => sum + r.minutiTotali);
    return Container(
      padding: const EdgeInsets.fromLTRB(25, 20, 25, 40),
      decoration: BoxDecoration(color: Colors.teal.shade900, borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("TOTALE ORE", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
          Text("${tot ~/ 60}h ${tot % 60}m", style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class HistoryPage extends StatefulWidget {
  final List<WorkRow> rows;
  final Function(List<WorkRow>) onUpdate;
  const HistoryPage({super.key, required this.rows, required this.onUpdate});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  Widget build(BuildContext context) {
    widget.rows.sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(title: const Text("Cronologia")),
      body: widget.rows.isEmpty
          ? const Center(child: Text("Ancora nessuna sessione salvata"))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: widget.rows.length,
              itemBuilder: (context, index) {
                final r = widget.rows[index];
                return Dismissible(
                  key: UniqueKey(),
                  // SWIPE DA SINISTRA A DESTRA (startToEnd)
                  direction: DismissDirection.startToEnd,
                  onDismissed: (direction) {
                    setState(() => widget.rows.removeAt(index));
                    widget.onUpdate(widget.rows);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sessione eliminata")));
                  },
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(Icons.delete_forever, color: Colors.white, size: 30),
                  ),
                  child: Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      title: Text(DateFormat('EEEE dd MMMM', 'it_IT').format(r.date).toUpperCase(),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal)),
                      subtitle: Text("${r.start.format(context)} - ${r.end.format(context)}"),
                      trailing: Text(r.oreFormattate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
