import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdvanceBookingPage extends StatefulWidget {
  const AdvanceBookingPage({Key? key}) : super(key: key);

  @override
  State<AdvanceBookingPage> createState() => _AdvanceBookingPageState();
}

class _AdvanceBookingPageState extends State<AdvanceBookingPage> {
  DateTime? _selectedDate;
  String? _selectedDepartment;
  String? _selectedSlot;

  final List<String> _departments = const [
    "Cardiology",
    "Neurology",
    "Orthopedics",
    "Gynecology",
    "Pediatrics",
    "Dermatology"
  ];

  // Department -> slots mapping
  final Map<String, List<String>> _slots = const {
    "Cardiology": ["09:00 AM - 10:00 AM", "10:00 AM - 11:00 AM"],
    "Neurology": ["11:00 AM - 12:00 PM", "01:00 PM - 02:00 PM"],
    "Orthopedics": ["02:00 PM - 03:00 PM", "03:00 PM - 04:00 PM"],
    "Gynecology": ["09:30 AM - 10:30 AM", "11:30 AM - 12:30 PM"],
    "Pediatrics": ["10:30 AM - 11:30 AM", "01:30 PM - 02:30 PM"],
    "Dermatology": ["03:30 PM - 04:30 PM", "04:30 PM - 05:30 PM"],
  };

  final _formKey = GlobalKey<FormState>();

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _confirmBooking() {
    if (_formKey.currentState?.validate() != true) return;

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a date')));
      return;
    }

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Select Appointment Type'),
          content: const Text('Choose Online or Offline appointment'),
          actions: [
            TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, '/add-online-appointment',
                      arguments: AdvanceBookingArguments(
                        date: _selectedDate!,
                        department: _selectedDepartment!,
                        slot: _selectedSlot!,
                      ));
                },
                child: const Text('Online')),
            TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, '/add-offline-appointment',
                      arguments: AdvanceBookingArguments(
                        date: _selectedDate!,
                        department: _selectedDepartment!,
                        slot: _selectedSlot!,
                      ));
                },
                child: const Text('Offline')),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableSlots =
    _selectedDepartment == null ? <String>[] : _slots[_selectedDepartment!]!;

    return Scaffold(
      appBar: AppBar(title: const Text('Advance Booking')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              ListTile(
                title: const Text('Select Date'),
                subtitle: Text(
                  _selectedDate == null
                      ? 'Tap to choose the date'
                      : DateFormat('EEE, MMM d, y').format(_selectedDate!),
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: _chooseDate,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Select Department',
                  border: OutlineInputBorder(),
                ),
                items: _departments
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                value: _selectedDepartment,
                onChanged: (val) {
                  setState(() {
                    _selectedDepartment = val;
                    _selectedSlot = null;
                  });
                },
                validator: (val) =>
                val == null || val.isEmpty ? 'Please select department' : null,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                    labelText: 'Select Slot', border: OutlineInputBorder()),
                items: availableSlots
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                value: _selectedSlot,
                onChanged: (val) => setState(() => _selectedSlot = val),
                validator: (val) =>
                val == null || val.isEmpty ? 'Please select slot' : null,
              ),
              const SizedBox(height: 30),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _confirmBooking,
                  child: const Text('Confirm Booking', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdvanceBookingArguments {
  final DateTime date;
  final String department;
  final String slot;

  AdvanceBookingArguments({
    required this.date,
    required this.department,
    required this.slot,
  });
}
