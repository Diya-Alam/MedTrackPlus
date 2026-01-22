// lib/models/medication_adherence_log.dart

enum AdherenceStatus {
  takenOnTime,
  takenLate,
  skipped,
  forgotten,
}

class MedicationAdherenceLog {
  final String reminderId;        // ID of the reminder
  final String medicationName;    // Name of the medication
  final int dosage;               // Number of pills taken
  final DateTime scheduledTime;   // When the reminder was scheduled
  final DateTime loggedTime;      // When the action was logged
  final AdherenceStatus status;   // Adherence status

  MedicationAdherenceLog({
    required this.reminderId,
    required this.medicationName,
    required this.dosage,
    required this.scheduledTime,
    required this.loggedTime,
    required this.status,
  });

  /// Normalized date key (year-month-day only)
  DateTime get dateKey =>
      DateTime(scheduledTime.year, scheduledTime.month, scheduledTime.day);
}
