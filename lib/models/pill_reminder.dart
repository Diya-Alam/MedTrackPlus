// lib/models/pill_reminder.dart
import 'package:flutter/material.dart';

class PillReminder {
  final String id;
  final String medicationName;
  final String schedule; // e.g. Daily, Weekly
  final TimeOfDay time;
  final DateTime startDate;
  final int repeatDays;
  final int durationDays;

  PillReminder({
    required this.id,
    required this.medicationName,
    required this.schedule,
    required this.time,
    required this.startDate,
    required this.repeatDays,
    required this.durationDays,
  });
}
