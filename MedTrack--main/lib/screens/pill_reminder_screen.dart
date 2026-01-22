import 'package:flutter/material.dart';
import '../models/medication_model.dart';
import '../services/database_service.dart';
import '../models/medication_adherence_log.dart';

// --- GLOBAL LIST ---
// This sits outside the class so it is accessible globally across the app
List<MedicationAdherenceLog> globalAdherenceLogs = [];

class PillReminderScreen extends StatefulWidget {
  final bool isGuest;
  const PillReminderScreen({super.key, required this.isGuest});

  @override
  State<PillReminderScreen> createState() => _PillReminderScreenState();
}

class _PillReminderScreenState extends State<PillReminderScreen> {
  final DatabaseService _dbService = DatabaseService();

  // Function to show the dialog to add a new medicine
  void _showAddDialog() async {
    final nameController = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Add Daily Medicine"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: "Medicine Name",
                  labelText: "Name",
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                title: Text("Time: ${selectedTime.format(context)}"),
                trailing: const Icon(Icons.access_time, color: Colors.blue),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setDialogState(() => selectedTime = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  _dbService.addMedication(Medication(
                    id: '', // Firestore generates this ID
                    name: nameController.text,
                    reminderTime: "${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}",
                  ));
                  Navigator.pop(context);
                }
              },
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );
  }

  // Function to mark medicine as taken and log it
  void _markAsTaken(Medication med) {
    _dbService.markAsTaken(med.id);

    // Create a new log entry
    final log = MedicationAdherenceLog(
      reminderId: med.id,
      medicationName: med.name,
      dosage: 1, 
      scheduledTime: DateTime.now(), 
      loggedTime: DateTime.now(),
      status: AdherenceStatus.takenOnTime,
    );

    // Add to the global list for reports
    globalAdherenceLogs.add(log);

    // Provide feedback to the user
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("${med.name} marked as taken!")),
    );

    setState(() {}); // Refresh the UI
  }

  @override
  Widget build(BuildContext context) {
    // Determine theme-aware colors
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Daily Reminders"),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: widget.isGuest ? null : _showAddDialog,
        backgroundColor: widget.isGuest ? Colors.grey : Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<List<Medication>>(
        stream: _dbService.medications,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text("Error loading medications"));
          }
          
          final meds = snapshot.data ?? [];

          if (meds.isEmpty) {
            return const Center(
              child: Text("No medications added yet.\nTap + to start.", 
              textAlign: TextAlign.center),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: meds.length,
            itemBuilder: (context, index) {
              final med = meds[index];
              
              // Check if taken today (assuming lastTaken is a DateTime)
              bool isTakenToday = med.lastTaken != null &&
                  med.lastTaken!.day == DateTime.now().day &&
                  med.lastTaken!.month == DateTime.now().month &&
                  med.lastTaken!.year == DateTime.now().year;

              return Dismissible(
                key: Key(med.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => _dbService.deleteMedication(med.id),
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: Card(
                  elevation: 2,
                  color: isTakenToday 
                      ? Colors.green.withOpacity(0.1) 
                      : (isDarkMode ? const Color(0xFF1C1C1E) : Colors.white),
                  child: ListTile(
                    leading: Icon(
                      Icons.medication,
                      color: isTakenToday ? Colors.green : Colors.blue,
                    ),
                    title: Text(
                      med.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration: isTakenToday ? TextDecoration.lineThrough : null,
                        color: isTakenToday ? Colors.grey : (isDarkMode ? Colors.white : Colors.black87),
                      ),
                    ),
                    subtitle: Text(
                      "Daily at ${med.reminderTime}",
                      style: TextStyle(color: isDarkMode ? Colors.white70 : Colors.black54),
                    ),
                    trailing: isTakenToday
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : ElevatedButton(
                            onPressed: () => _markAsTaken(med),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text("TAKE"),
                          ),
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