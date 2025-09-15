import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Providers/Appointment_Provider.dart';

class MyAppointmentsPage extends StatelessWidget {
  const MyAppointmentsPage({Key? key}) : super(key: key);

  void _showAppointmentsList(
      BuildContext context, List<Appointment> appointments, bool online) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          minChildSize: 0.3,
          builder: (ctx, scrollController) {
            return Container(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Container(
                    width: 50,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  Text(
                    online ? 'Online Appointments' : 'Offline Appointments',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: appointments.length,
                      itemBuilder: (context, index) {
                        final appt = appointments[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          elevation: 4,
                          child: ListTile(
                            leading: Icon(
                                online
                                    ? Icons.computer
                                    : Icons.location_on,
                                color: Colors.teal),
                            title: Text(appt.id),
                            subtitle: Text(
                              '${appt.department}\n${DateFormat('EEE, MMM d, y').format(appt.date)}\n'
                                  'Slot: ${appt.slot}\n${appt.details}',
                            ),
                            trailing: Text(
                              appt.status,
                              style: TextStyle(
                                  color: appt.status.toLowerCase() == 'confirmed'
                                      ? Colors.green
                                      : Colors.grey,
                                  fontWeight: FontWeight.bold),
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appointmentProvider = context.watch<AppointmentProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('My Appointments')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 32),
        children: [
          _MyAppointmentCard(
            icon: Icons.computer,
            title: 'Online Appointments',
            onTap: () {
              _showAppointmentsList(
                  context, appointmentProvider.onlineAppointments, true);
            },
          ),
          _MyAppointmentCard(
            icon: Icons.location_on,
            title: 'Offline Appointments',
            onTap: () {
              _showAppointmentsList(
                  context, appointmentProvider.offlineAppointments, false);
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _MyAppointmentCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MyAppointmentCard(
      {Key? key, required this.icon, required this.title, required this.onTap})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Column(
            children: [
              Icon(icon, size: 48, color: Colors.teal.shade700),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                    color: Colors.teal.shade900,
                    fontSize: 18,
                    fontWeight: FontWeight.w600),
              )
            ],
          ),
        ),
      ),
    );
  }
}
