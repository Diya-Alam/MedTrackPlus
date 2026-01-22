// lib/models/medication_adherence_log.dart

enum AdherenceStatus {
  takenOnTime,
  takenLate,
  skipped,
  forgotten,
}

class MedicationAdherenceLog {
  final String reminderId;
  final String medicationName;
  final int dosage; // number of pills
  final DateTime scheduledTime;
  final DateTime loggedTime;
  final AdherenceStatus status;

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
