/// Appointment data model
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
