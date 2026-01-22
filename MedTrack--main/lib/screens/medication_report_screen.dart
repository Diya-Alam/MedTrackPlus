// lib/screens/medication_report_screen.dart

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
// Important: Import the file where globalAdherenceLogs is defined
import 'pill_reminder_screen.dart'; 
import '../models/medication_adherence_log.dart';

// --- Widget to display the dosage trend chart ---
class DosageTrendChart extends StatelessWidget {
  final List<MedicationAdherenceLog> logs;

  const DosageTrendChart({super.key, required this.logs});

  Map<DateTime, int> _calculateDailyDosage() {
    final dailyDosage = <DateTime, int>{};
    for (var log in logs.where(
      (l) =>
          l.status != AdherenceStatus.skipped &&
          l.status != AdherenceStatus.forgotten,
    )) {
      final dateKey = log.dateKey;
      dailyDosage[dateKey] = (dailyDosage[dateKey] ?? 0) + log.dosage;
    }
    return dailyDosage;
  }

  @override
  Widget build(BuildContext context) {
    final dailyDosage = _calculateDailyDosage();
    if (dailyDosage.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: Center(child: Text("No dosage data recorded for chart.")),
        ),
      );
    }

    final sortedDates = dailyDosage.keys.toList()..sort((a, b) => a.compareTo(b));
    final displayDates = sortedDates.length > 7
        ? sortedDates.sublist(sortedDates.length - 7)
        : sortedDates;

    final maxDosage = dailyDosage.values.reduce((a, b) => a > b ? a : b).toDouble();
    final effectiveMax = maxDosage > 0 ? maxDosage : 1.0;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 7 Days Dosage Trend',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Container(
              height: 150,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: displayDates.map((date) {
                  final dosage = dailyDosage[date]!.toDouble();
                  final normalizedHeight = dosage / effectiveMax;
                  final dayLabel = DateFormat('E').format(date);

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(dosage.round().toString(), style: const TextStyle(fontSize: 10)),
                      const SizedBox(height: 4),
                      Container(
                        width: 15,
                        height: 100 * normalizedHeight,
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(dayLabel, style: const TextStyle(fontSize: 10)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Main Report Screen Widget ---
class MedicationReportScreen extends StatefulWidget {
  final bool isGuest;
  const MedicationReportScreen({super.key, required this.isGuest});

  @override
  State<MedicationReportScreen> createState() => _MedicationReportScreenState();
}

class _MedicationReportScreenState extends State<MedicationReportScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  String _selectedReportType = 'Daily';
  final List<String> _reportOptions = ['Daily', 'Monthly', 'Annual'];

  // FIX: Access the top-level list directly instead of PillReminderScreen.adherenceLogs
  List<MedicationAdherenceLog> get _logs => globalAdherenceLogs;

  Map<DateTime, List<MedicationAdherenceLog>> _getLogsByDay() {
    final Map<DateTime, List<MedicationAdherenceLog>> map = {};
    for (var log in _logs) {
      final dateKey = log.dateKey;
      map.putIfAbsent(dateKey, () => []).add(log);
    }
    return map;
  }

  Color _getAdherenceColor(DateTime day) {
    final dateKey = DateTime(day.year, day.month, day.day);
    final logsForDay = _getLogsByDay()[dateKey] ?? [];
    if (logsForDay.isEmpty) return Colors.transparent;

    if (logsForDay.any((log) => log.status == AdherenceStatus.skipped)) return Colors.red;
    if (logsForDay.any((log) => log.status == AdherenceStatus.takenLate)) return Colors.orange;
    return Colors.green;
  }

  Widget _generateReportList() {
    List<MedicationAdherenceLog> filteredLogs = [];
    String title;
    final targetDate = _selectedReportType == 'Daily' ? _selectedDay : _focusedDay;

    if (_selectedReportType == 'Daily') {
      title = 'Daily Report: ${DateFormat('MMM d, yyyy').format(targetDate)}';
      filteredLogs = _logs.where((log) => isSameDay(log.dateKey, targetDate)).toList();
    } else if (_selectedReportType == 'Monthly') {
      title = 'Monthly: ${DateFormat('MMMM yyyy').format(targetDate)}';
      filteredLogs = _logs.where((log) => 
        log.scheduledTime.year == targetDate.year && log.scheduledTime.month == targetDate.month).toList();
    } else {
      title = 'Annual Report: ${targetDate.year}';
      filteredLogs = _logs.where((log) => log.scheduledTime.year == targetDate.year).toList();
    }

    if (filteredLogs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text('No records found for this period.')),
      );
    }

    final Map<String, List<MedicationAdherenceLog>> logsByMedication = {};
    for (var log in filteredLogs) {
      logsByMedication.putIfAbsent(log.medicationName, () => []).add(log);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        ...logsByMedication.entries.map((entry) => ExpansionTile(
          title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('Total Logs: ${entry.value.length}'),
          children: entry.value.map((log) => ListTile(
            leading: Icon(
              log.status == AdherenceStatus.takenOnTime ? Icons.check_circle : Icons.error,
              color: log.status == AdherenceStatus.takenOnTime ? Colors.green : Colors.orange,
            ),
            title: Text(log.status.name.toUpperCase()),
            trailing: Text(DateFormat('hh:mm a').format(log.loggedTime)),
          )).toList(),
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isGuest) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reports'), backgroundColor: Colors.red),
        body: const Center(child: Text("Guest users cannot view reports.")),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Medication Reports')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DosageTrendChart(logs: _logs),
            const SizedBox(height: 20),
            TableCalendar(
              firstDay: DateTime.utc(2024, 1, 1),
              lastDay: DateTime.now().add(const Duration(days: 365)),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              calendarFormat: CalendarFormat.month,
              eventLoader: (day) => _getLogsByDay()[DateTime(day.year, day.month, day.day)] ?? [],
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                  _selectedReportType = 'Daily';
                });
              },
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, events) {
                  if (events.isNotEmpty) {
                    return Positioned(
                      bottom: 1,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _getAdherenceColor(day),
                        ),
                      ),
                    );
                  }
                  return null;
                },
              ),
            ),
            const Divider(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("View Type:", style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: _selectedReportType,
                  items: _reportOptions.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => setState(() => _selectedReportType = v!),
                ),
              ],
            ),
            _generateReportList(),
          ],
        ),
      ),
    );
  }
}