import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:keficura/Screens/BookingPage.dart';
import 'package:provider/provider.dart';

import '../Providers/Appointment_Provider.dart';

class AddOnlineAppointmentPage extends StatefulWidget {
  const AddOnlineAppointmentPage({Key? key}) : super(key: key);

  @override
  State<AddOnlineAppointmentPage> createState() =>
      _AddOnlineAppointmentPageState();
}

class _AddOnlineAppointmentPageState extends State<AddOnlineAppointmentPage> {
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
    // For demo create 5 sample online appts from args.date + i days
    appointments = List.generate(5, (i) {
      final date = args.date.add(Duration(days: i));
      return Appointment(
          id: 'ONL${1000 + i}',
          department: args.department,
          slot: args.slot,
          date: date,
          status: 'Confirmed',
          details: 'Online appointment #${i + 1}',
          online: true);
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
      appBar: AppBar(title: const Text('Online Appointments')),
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
              leading: const Icon(Icons.computer, color: Colors.teal),
              title: Text(appt.id),
              subtitle: Text('${appt.department}\nDate: $formattedDate\nSlot: ${appt.slot}'),
              trailing: Text(appt.status,
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}
