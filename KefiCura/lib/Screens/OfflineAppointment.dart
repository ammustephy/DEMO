import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:keficura/Screens/BookingPage.dart';
import 'package:provider/provider.dart';

import '../Providers/Appointment_Provider.dart';

class AddOfflineAppointmentPage extends StatefulWidget {
  const AddOfflineAppointmentPage({Key? key}) : super(key: key);

  @override
  State<AddOfflineAppointmentPage> createState() =>
      _AddOfflineAppointmentPageState();
}

class _AddOfflineAppointmentPageState extends State<AddOfflineAppointmentPage> {
  late AdvanceBookingArguments args;

  late List<Appointment> appointments;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is AdvanceBookingArguments) {
      args = arg;
      _populateList();
    }
  }

  void _populateList() {
    // For demo create 3 sample offline appts from args.date + i days
    appointments = List.generate(3, (i) {
      final date = args.date.add(Duration(days: i));
      return Appointment(
          id: 'OFF${2000 + i}',
          department: args.department,
          slot: args.slot,
          date: date,
          status: 'Confirmed',
          details: 'Offline appointment #${i + 1}',
          online: false);
    });

    final appointmentProvider =
    Provider.of<AppointmentProvider>(context, listen: false);
    for (var appt in appointments) {
      appointmentProvider.addAppointment(appt);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Appointments')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: appointments.length,
        itemBuilder: (context, index) {
          final appt = appointments[index];
          final formattedDate = DateFormat('EEE, MMM d, y').format(appt.date);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 3,
            child: ListTile(
              leading: const Icon(Icons.location_on, color: Colors.teal),
              title: Text(appt.id),
              subtitle: Text('${appt.department}\nDate: $formattedDate\nSlot: ${appt.slot}'),
              trailing: Text(appt.status,
                  style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}
