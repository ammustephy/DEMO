import 'package:flutter/material.dart';

class AppointmentProvider extends ChangeNotifier {
  final List<Appointment> _onlineAppointments = [];
  final List<Appointment> _offlineAppointments = [];

  List<Appointment> get onlineAppointments => List.unmodifiable(_onlineAppointments);
  List<Appointment> get offlineAppointments => List.unmodifiable(_offlineAppointments);

  List<Appointment> get activeAppointments {
    final now = DateTime.now();
    return [
      ..._onlineAppointments.where(
              (a) => a.status.toLowerCase() == 'confirmed' && a.date.isAfter(now)),
      ..._offlineAppointments.where(
              (a) => a.status.toLowerCase() == 'confirmed' && a.date.isAfter(now)),
    ];
  }

  void addAppointment(Appointment appointment) {
    if (appointment.online) {
      _onlineAppointments.add(appointment);
    } else {
      _offlineAppointments.add(appointment);
    }
    notifyListeners();
  }
}

class Appointment {
  final String id;
  final String department;
  final String slot;
  final DateTime date;
  final String status;
  final String details;
  final bool online;

  Appointment({
    required this.id,
    required this.department,
    required this.slot,
    required this.date,
    required this.status,
    required this.details,
    required this.online,
  });
}
